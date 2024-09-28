# Ref
# - portfetch::checkfiles()

# Unlike "archive", mirrors for distfiles, patchfiles are only colllected in proc
#  macports-base/src/port1.0/portfetch.tcl::portfetch::checkfiles()
# Mirror sites "macports_distfiles" is used for like github releases sites,
#  only disable this kind of mirror for now.
namespace eval portfetch::mirror_sites {}
set portfetch::mirror_sites::sites(macports_distfiles) {}

# NOTE: pypi, ruby mirrors can be set through:
# - set portfetch::mirror_sites::sites(pypi)
# - set portfetch::mirror_sites::sites(ruby)
