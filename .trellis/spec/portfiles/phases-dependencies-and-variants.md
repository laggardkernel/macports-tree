# Portfile Phases, Dependencies, and Variants

## Start With PortGroup Defaults

Load the standard or local PortGroup that owns the language/toolchain behavior, then override only what this package needs. Examples:

- `net/you-get/Portfile` lets `python 1.0` plus local `venv 1.0` create the isolated runtime and only adds completions in `post-destroot`.
- `devel/markdownlint-cli/Portfile` supplies package metadata and lets local `node_venv 1.0` own installation.
- `www/caddy-custom/Portfile` overrides Go build and destroot behavior because xcaddy builds a customized binary.

Before clearing a phase with `build {}` or replacing a command, inspect the loaded PortGroup’s defaults and comments. `node_venv-1.0.tcl` explicitly restores the build procedure changed by the upstream npm PortGroup; accidental phase replacement can bypass that contract.

`node_venv 1.0` loads npm 1.0, which assumes a registry `.tgz` and sets `extract.only` empty. A git-archive consumer must restore extract after both PortGroups (`extract.suffix .tar.gz` and `extract.only [portextract::disttagclean $distfiles]`), then replace `build.cmd` with a custom `build {}` while leaving destroot to `node_venv`. `www/unblock-netease-music/Portfile` and `devel/paseo-server/Portfile` do this. Paseo packs workspace tgzs and `npm install --global --prefix=${node_venv.workpath_dir}`; do not `npm install` the GitHub archive distfile.

## Dependencies

Use the dependency class that matches when the tool or library is required:

- `depends_build-append` for build-only tools, such as pnpm in `devel/grok2api/Portfile`.
- `depends_lib-append` for linked/runtime libraries, such as `net/aria2-custom/Portfile`.
- `depends_run-append` for executables needed after installation, such as rtmpdump in `net/you-get/Portfile`.
- `path:<installed-path>:<port>` when any provider of a compatible executable or library is acceptable; service ports use this for their managed daemon.
- `port:<name>` when the exact MacPorts package is required.

Prefer `-append`, `-delete`, or `-replace` when a PortGroup already contributes dependencies. Direct assignment can erase automatic dependencies. `net/aria2-custom/Portfile` documents the related ordering constraint for `use_*` settings.

## Phase Boundaries

Keep operations in the MacPorts phase that owns them:

- `post-extract` normalizes extracted source layout (`sysutils/rime-wanxiang-update/Portfile`).
- `patch`/`post-patch` changes source before configuration (`net/aria2-custom/Portfile`).
- `pre-build` prepares language dependencies or generated frontend assets (`devel/grok2api/Portfile`).
- `destroot` installs only into `${destroot}${prefix}` and other staged `${destroot}` paths.
- `post-destroot` augments staged output, installs bundled support files, replaces placeholders, and creates staged symlinks.
- `post-activate` creates initial mutable configuration/data only when missing.

Use `system -W <directory> "<command>"` when an external command must run in a specific directory. Use Tcl file operations and MacPorts helpers where possible: `xinstall`, `copy`, `move`, `file`, `ln`, and `reinplace`.

## Staging and Installed Paths

Never write directly to `${prefix}` during `destroot` or `post-destroot`; prepend `${destroot}` to the target. References stored inside symlinks, plist values, scripts, or generated configuration use the eventual installed path without `${destroot}`.

Examples:

- `www/collie/Portfile` stages `${prefix}/share/${name}` at `${destroot}${prefix}/share/${name}`.
- `net/sing-box-ref1nd/Portfile` creates a staged symlink under `${destroot}/Library/LaunchDaemons` whose target is the final `${prefix}/etc/LaunchDaemons/...` path.
- `devel/grok2api/Portfile` rewrites its example config to final `${prefix}` paths while editing the staged `${destroot}` file.

Use explicit modes: `0755` for executable files/directories and `0644` for ordinary files. The tree sometimes spells these as `755`/`644`; use the zero-padded form for new code.

## Mutable State and Activation

Package immutable examples in `destroot`, then initialize mutable state in `post-activate` only if absent. Never overwrite an operator’s existing configuration on upgrade.

Preferred examples:

- `devel/grok2api/Portfile` installs `config.yaml.example`, copies it to `config.yaml` only when missing, and preserves existing secrets.
- `net/cdns/Portfile` installs an example under `share/examples` and creates the live config only on first activation.
- `net/sing-box-ref1nd/Portfile` follows the same `.example` pattern.

Declare required empty directories through `destroot.keepdirs` when they must exist in the package image, as in `www/collie/Portfile`.

## Variants, Platforms, and Subports

Keep conditional behavior local to its declaration:

- Put variant-specific dependencies and configure/build arguments inside the `variant` block (`net/aria2-custom/Portfile`).
- Use `variant_isset` only where behavior depends on the final selected variants.
- Put OS-version conditions inside `platform darwin` blocks and fail early with a useful error for unsupported systems (`net/sing-box-ref1nd/Portfile`).
- Keep stable/development source, conflict, revision, patch, and livecheck behavior in their corresponding `if {${subport} ...}` or `subport` block (`devel/grok2api/Portfile`, `sysutils/tmux-custom/Portfile`).

When adding a subport, verify both the base port and every subport through a full `portindex -e` parse; one Portfile can emit multiple index entries.

## Failure Handling

Fail at the phase where the invariant is established. `www/collie/Portfile` checks that build output and required runtime dependencies exist immediately after their build commands and returns `-code error` with the missing path. Use `ui_info` for phase progress, `ui_error` before an intentional compatibility failure, and an actionable Tcl error message.
