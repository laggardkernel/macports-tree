# -*- coding: utf-8; mode: tcl; tab-width: 4; indent-tabs-mode: nil; c-basic-offset: 4 -*- vim:fenc=utf-8:ft=tcl:et:sw=4:ts=4:sts=4

proc lkutil_write_env_script {file target args_or_env {env ""}} {
    if {[llength $env] == 0} {
        # If env is empty/nil, check if args_or_env is a dict (Hash)
        if {[string is list $args_or_env] && [llength $args_or_env] % 2 == 0} {
            set env $args_or_env
            set args ""
        } else {
            set args $args_or_env
        }
    } else {
        set args $args_or_env
    }

    set env_export ""
    dict for {key value} $env {
        append env_export "$key=\"$value\" "
    }

    set dirname [file dirname $file]
    xinstall -d $dirname

    set fobj [open $file w 0755]
    puts $fobj "#!/bin/bash"
    puts $fobj "${env_export}exec \"[file normalize $target]\" $args \"\$@\""
    close $fobj
}

proc lkutil_env_script_all_files {src dst env} {
    global destroot
    xinstall -d $dst
    foreach file [glob -nocomplain ${src}/*] {
        if {[file isfile $file]} {
            set filename [file tail $file]
            set exec_file [regsub "^${destroot}" ${file} ""]
            set new_file ${dst}/${filename}
            if {[file exists $new_file]} {
                error "File $new_file already exists"
            }
            lkutil_write_env_script $new_file $exec_file $env
        }
    }
}
