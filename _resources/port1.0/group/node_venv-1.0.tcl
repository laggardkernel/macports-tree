# -*- coding: utf-8; mode: tcl; tab-width: 4; indent-tabs-mode: nil; c-basic-offset: 4 -*- vim:fenc=utf-8:ft=tcl:et:sw=4:ts=4:sts=4

namespace eval node_venv {
}

# https://github.com/macports/macports-ports/blob/master/_resources/port1.0/group/npm-1.0.tcl
PortGroup npm 1.0
# TEMP: npm10 fails to be built on some versions of macOS
default npm.version 10
default npm.nodejs_version 22
# revert 'build {}' in PortGroup npm, use build.cmd
ditem_key ${org.macports.build} procedure portbuild::build_main

options node_venv.pkg_path node_venv.console_scripts

default node_venv.relative_dir {libexec/${name}}
default node_venv.workpath_dir {${workpath}/${node_venv.relative_dir}}
default node_venv.prefix_dir {${prefix}/${node_venv.relative_dir}}
default node_venv.pkg_path {${distpath}/${distfiles}}
# TODO(lk): yarn support

# NPM_CONFIG_BUILD_FROM_SOURCE=true if build from git repo
default build.target ""
default build.cmd {
    ${prefix}/bin/npm install -ddd --global --prefix=${node_venv.workpath_dir} \
    ${node_venv.pkg_path}
}
pre-build {
    file mkdir ${node_venv.workpath_dir}
}

proc node_venv::add_port_actions {} {
    global node_venv.console_scripts node_venv.workpath_dir \
        node_venv.prefix_dir install.user install.group destroot name

    # Delay default statement, other {option}-append will trigger read trace.
    default node_venv.console_scripts {[list ${name}]}

    destroot {
        file rename ${node_venv.workpath_dir} ${destroot}${node_venv.prefix_dir}
        system "chown -R ${install.user}:${install.group} ${destroot}${node_venv.prefix_dir}"

        foreach f ${node_venv.console_scripts} {
            ln -s ${node_venv.prefix_dir}/bin/${f} ${destroot}${prefix}/bin/${f}
        }
    }
}
port::register_callback node_venv::add_port_actions
