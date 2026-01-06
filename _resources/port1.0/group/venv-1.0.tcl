# -*- coding: utf-8; mode: tcl; tab-width: 4; indent-tabs-mode: nil; c-basic-offset: 4 -*- vim:fenc=utf-8:ft=tcl:et:sw=4:ts=4:sts=4

namespace eval venv {
    set pkg_extra_str ""
}

# Depends on PortGroup python for python.default_version.
#  A group file will only source once, we source it here explictly,
#  and override some settings within.
PortGroup python 1.0

# Revert changes in PortGroup python
default build.target ""
# destroot.cmd
# destroot.destdir
# destroot.target
post-extract {
    file delete $env(HOME)/.pydistutils.cfg
    file delete -force $env(HOME)/.config/pip
}

# pkg_extra: [list extra1 extra2] -> string [extra1,extra2]
options venv.pkg_path venv.pkg_extra venv.console_scripts

default venv.relative_dir {libexec/${name}}
default venv.workpath_dir {${workpath}/${venv.relative_dir}}
default venv.prefix_dir {${prefix}/${venv.relative_dir}}
# defaults to worksrcpath for git repo. for wheel/egg, define it manually.
default venv.pkg_path {${worksrcpath}}

default use_configure no
default build.cmd {[venv_get_defaults build_cmd]}
default build.args {[venv_get_defaults build_args]}

# WARN:
# - {option}-append triggers read trace, which evaluates default declaration.
#   Delay {option}-append (with default access) thru callback or {[]} evaluation,
#   to make sure pkg Portfile sourced first.
# - list default should be handled thru callback to delay after Portfile sourced.
#   Otherwise -append in Portfile causes the default value always prepended first.
proc venv::add_port_actions {} {
    global name python.version venv.console_scripts
    default venv.console_scripts {[list ${name}]}
    depends_build-append port:py${python.version}-pip
}
port::register_callback venv::add_port_actions

proc venv_get_defaults {var} {
    global name python.bin \
        venv.workpath_dir venv.prefix_dir venv.pkg_path venv.pkg_extra
    # TODO: macports can't destroot '𝜋thon', the easter egg command, properly
    switch -- $var {
        build_cmd {
            return "${python.bin} -m venv ${venv.workpath_dir} \
            && find ${venv.workpath_dir}/bin -maxdepth 1 -name '?thon' -type l -delete \
            && ${venv.workpath_dir}/bin/pip install"
        }
        build_args {
            if {![info exists venv.pkg_extra]} {
                set venv::pkg_extra_str ""
            } else {
                set venv::pkg_extra_str "[join ${venv.pkg_extra} ,]"
                set venv::pkg_extra_str "\[${venv::pkg_extra_str}\]"
            }
            return "${venv.pkg_path}${venv::pkg_extra_str}"
        }
        default {
            error "unknown option $var"
        }
    }
}

proc venv::search_console_scripts {dir} {
    set scripts [list]
    set ignore_pattern {^python(\d*(\.\d+)*)?$}

    foreach file [glob -nocomplain -directory $dir -type f *] {
        if {[file executable $file] && \
            [file type $file] != "link" && \
            ![regexp $ignore_pattern [file tail $file]]} {
            lappend scripts $file
        }
    }

    return $scripts
}

# TODO: debug, info, msg. which should be used?
proc venv::_rewrite_shebang {file interp {regex {^#!.*python}}} {
    set fp [open $file r]
    set first_line [gets $fp]
    set rest_of_file [read $fp]
    close $fp

    if {[regexp $regex $first_line]} {
        ui_msg "$file"
        ui_info "$first_line -> $interp"

        # # comment out remaining part of the 1st line
        # seek $fp 0 start
        # puts -nonewline $fp "#!${interp}\n# "
        # flush $fp

        # or replace the 1st line
        set fp [open $file w]
        puts -nonewline $fp "#!${interp}\n"
        puts -nonewline $fp $rest_of_file
        flush $fp
        close $fp
    } else {
        ui_info "SKIPPED: $first_line"
    }
}

proc venv.rewrite_shebang {dir interp} {
    global UI_PREFIX
    ui_msg "$UI_PREFIX Rewriting shebangs for console scripts"
    set scripts [venv::search_console_scripts ${dir}]
    if {[llength $scripts] == 0} {
        ui_msg "No console script is found"
        return
    }
    foreach f ${scripts} {
        venv::_rewrite_shebang ${f} ${interp}
    }
}

destroot {
    file rename ${venv.workpath_dir} ${destroot}${venv.prefix_dir}
    system "chown -R ${install.user}:${install.group} ${destroot}${venv.prefix_dir}"

    foreach f ${venv.console_scripts} {
        ln -s ${venv.prefix_dir}/bin/${f} ${destroot}${prefix}/bin/${f}
    }

    venv.rewrite_shebang ${destroot}${venv.prefix_dir}/bin \
        ${venv.prefix_dir}/bin/python${python.branch}
}
