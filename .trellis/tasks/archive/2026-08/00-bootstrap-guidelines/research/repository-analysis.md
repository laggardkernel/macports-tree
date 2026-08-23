# Repository Analysis for Spec Bootstrap

## Scope and architecture

- This is a single-repository MacPorts overlay, not a frontend/backend application.
- It currently contains 19 tracked ports under `archivers/`, `devel/`, `net/`, `sysutils/`, and `www/`.
- Each port is rooted at `<category>/<port>/Portfile`; port-specific patches, launchd property lists, scripts, and other assets live under `<category>/<port>/files/`.
- Four local PortGroups live under `_resources/port1.0/group/`: `venv`, `node_venv`, `ruby_venv`, and `lkutil`.
- `PortIndex` and `PortIndex.quick` are generated and ignored by `.gitignore`; they are not source files.

## Repeated local patterns

- Portfiles use Tcl, the MacPorts modeline, four-space indentation, aligned option values, and phase hooks such as `pre-build`, `destroot`, `post-destroot`, and `post-activate`.
- All current ports explicitly use `checksum.skip`; most licenses also include `Nomirror`. The spec should record this repository policy as current reality rather than importing the public MacPorts checksum policy.
- Upstream version bumps reset `revision` to `0` (`7055133`), while packaging-only changes increment it (`9b3a8e1`).
- Go, Python, Node, Ruby, GitHub, CMake, and legacy-support PortGroups supply defaults; Portfiles override only the phases or options needed for local packaging.
- Service ports install a raw plist below `${prefix}/etc/LaunchDaemons`, replace `@@...@@` tokens in the staged file, symlink it into `/Library/LaunchDaemons`, and use `startupitem.create no` with `startupitem.type launchd`.
- Mutable configuration and data are created without overwriting existing user state during `post-activate`; examples include `devel/grok2api/Portfile`, `net/cdns/Portfile`, and `net/sing-box-ref1nd/Portfile`.
- Local PortGroups use lazy `default` values and `port::register_callback` when a default or dependency must be resolved after the consuming Portfile has loaded.

## Validation observations

- `port lint --nitpick` works from each port directory, but returns success even when it prints lint errors. Verification must inspect output, not only the process exit code.
- A full-tree parse succeeds for all 22 ports/subports with `portindex -e -o <temporary-directory> .`.
- Most plist templates pass `plutil -lint` directly. `www/unblock-netease-music/files/org.macports.unblock-netease-music.plist` contains the structural token `@@ENVIRONMENT@@`; it must be rendered into a temporary copy before plist validation.
- All three tracked executable shell helpers pass `bash -n`.
- The full nitpick lint baseline contains pre-existing findings in several ports, including errors in `net/mkcert-custom`, `net/openvpn2-service`, `net/tailscale-service`, and `sysutils/lunchy`. Bootstrap work does not modify those product files.

## Spec reshaping decision

Delete the non-applicable generated `backend/` and `frontend/` templates. Use these single-repository spec layers instead:

- `portfiles/`
- `portgroups/`
- `support-files/`
- `maintenance/`
- `guides/` for cross-layer review and reuse prompts tailored to this port tree
