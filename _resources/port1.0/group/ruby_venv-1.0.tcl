# -*- coding: utf-8; mode: tcl; tab-width: 4; indent-tabs-mode: nil; c-basic-offset: 4 -*- vim:fenc=utf-8:ft=tcl:et:sw=4:ts=4:sts=4

namespace eval ruby_venv {
}

options ruby_venv.bin ruby_venv.gem_home ruby_venv.console_scripts

default ruby_venv.relative_dir {libexec/${name}}
default ruby_venv.workpath_dir {${workpath}/${ruby_venv.relative_dir}}
default ruby_venv.prefix_dir {${prefix}/${ruby_venv.relative_dir}}

default gem.bin /usr/bin/gem
default gem_home.relative_dir {${ruby_venv.relative_dir}/libexec}
default gem_home.workpath_dir {${workpath}/${gem_home.relative_dir}}
default gem_home.prefix_dir {${prefix}/${gem_home.relative_dir}}

use_configure no
default build.cmd {[ruby_venv_get_defaults build_cmd]}
default build.target ""

proc ruby_venv::add_port_actions {} {
    global name gem_home.workpath_dir ruby_venv.console_scripts
    default ruby_venv.console_scripts {[list ${name}]}
    build.env-append GEM_HOME=${gem_home.workpath_dir}
}
port::register_callback ruby_venv::add_port_actions

proc ruby_venv_get_defaults {var} {
    global name version gem.bin
    switch -- $var {
        build_cmd {
            return "${gem.bin} build ${name}.gemspec \
            && echo 'Installing gem' \
            && ${gem.bin} install --verbose ${name}-${version}.gem"
        }
        default {
            error "unknown option $var"
        }
    }
}

pre-build {
    file mkdir ${gem_home.workpath_dir}
}

destroot {
    file rename ${ruby_venv.workpath_dir} ${destroot}${ruby_venv.prefix_dir}
    system "chown -R ${install.user}:${install.group} ${destroot}${ruby_venv.prefix_dir}"

    foreach f ${ruby_venv.console_scripts} {
        ln -s ${ruby_venv.prefix_dir}/bin/${f} ${destroot}${prefix}/bin/${f}
    }
}
# TODO: brew bin.env_script_all_files(libexec/"bin", GEM_HOME: ENV["GEM_HOME"])
