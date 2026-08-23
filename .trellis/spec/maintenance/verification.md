# Verification

## Inspect the Diff Boundary First

This tree may contain unrelated work. Start and end by checking `git status --short` and a path-scoped diff. Do not clean, reset, stage, or rewrite another port’s changes.

## Portfile Lint

Run from the affected port directory so MacPorts resolves that Portfile:

```sh
cd www/collie
port lint --nitpick
```

Read the output. In the installed MacPorts version used during bootstrap, `port lint --nitpick` returned exit code 0 even for ports where it printed `Error:` lines. A successful process exit is therefore insufficient; require zero new errors/warnings, and record any accepted pre-existing findings.

The bootstrap baseline has known findings outside this documentation task, including lint errors in `net/mkcert-custom`, `net/openvpn2-service`, `net/tailscale-service`, and `sysutils/lunchy`, plus warnings in several ports. Do not silently broaden a packaging task to fix them, but do not introduce additional findings.

## Full-Tree Parse Without Modifying Generated Files

Parse every Portfile and subport into a temporary index:

```sh
tmp=$(mktemp -d)
portindex -e -o "$tmp" .
rc=$?
rm -rf "$tmp"
exit $rc
```

Run this from the repository root. `-e` reports failure through the command status when a port cannot be parsed. The bootstrap baseline parses 22 ports/subports with zero failures. Using `-o` keeps ignored working-tree `PortIndex` files untouched.

## Local PortGroup Changes

Find every consumer and lint each one, then run the full-tree parse:

```sh
rg 'PortGroup +node_venv 1\.0' -g Portfile
```

Current consumer mappings are listed in `../portgroups/index.md`. Update that table when adding or removing a consumer.

## Launchd Plists

For an XML-valid template:

```sh
plutil -lint path/to/files/org.macports.name.plist
```

When a token represents raw XML rather than string content, render a temporary copy first. `www/unblock-netease-music/files/org.macports.unblock-netease-music.plist` contains `@@ENVIRONMENT@@` and is the current exception; direct `plutil -lint` is expected to fail until that token is removed or replaced.

Also search for unreplaced tokens in the staged/installed plist and ensure its referenced executable, config, working directory, and log/data directories are supplied by the package lifecycle.

## Shell Helpers

For each touched executable helper:

```sh
bash -n path/to/helper
shellcheck path/to/helper
```

Then exercise its usage/error paths and argument forwarding without invoking unsafe system changes. For a service wrapper, functional installation and launchd testing require explicit approval because they modify the local MacPorts installation and system LaunchDaemons.

## Patches

Verify a patch against the exact selected upstream source using the MacPorts extract/patch flow. Inspect both the patch output and resulting source. A patch-only packaging change also requires a revision increment.

If running a MacPorts phase would modify a shared work directory, first confirm that no unrelated in-progress build depends on it. `*/*/work` is ignored and must never enter the diff.

## Verification Matrix

| Changed area | Minimum checks |
| --- | --- |
| One Portfile | `port lint --nitpick` for that port; full temporary `portindex -e` parse |
| Local PortGroup | Find all consumers; lint every consumer; full temporary index parse |
| Plist/service path | Portfile checks; rendered `plutil -lint`; token/path/state review |
| Bash helper | Portfile checks; `bash -n`; `shellcheck`; command dispatch/error-path exercise |
| Patch | Portfile checks; apply through matching MacPorts patch phase; inspect result |
| Version/livecheck | Revision rule; old-value search; source/patch review; lint and full parse |

A real build/install/runtime test is stronger than parsing and should be added when the task’s risk and local environment permit it. State clearly when system-level verification was not performed.
