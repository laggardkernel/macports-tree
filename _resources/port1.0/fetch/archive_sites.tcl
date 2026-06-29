# Ref
# - https://github.com/macports/macports-base
# - macports-base/src/package1.0/portarchivefetch.tcl
# - macports-base/src/port1.0/portfetch.tcl
# - macports-base/src/port1.0/fetch_common.tcl

# Check code in portarchivefetch.tcl, mirror sites are collected early:
#  default archive_sites {[portarchivefetch::filter_sites]}
#  Modifying portfetch::mirror_sites is too late for "archive".
namespace eval portfetch::mirror_sites {}
set portfetch::mirror_sites::sites(macports_archives) {}

options archive_sites
set portfetch::mirror_sites::archive_allowlist [list eza]

if {[lsearch -exact \
        $portfetch::mirror_sites::archive_allowlist \
        $::PortInfo(name)] == -1} {
    ui_info "--->  Skip fetching archive according to archive_sites.tcl"
    default archive_sites {}
}
