# Scripts, Patches, and Other Bundled Assets

## Portfile Ownership

A file under `<category>/<port>/files/` is part of that port’s packaging contract. The Portfile must install it through `${filespath}` or declare it through `patchfiles`. Review and version the Portfile and asset together.

Before adding a file, search both its proposed name and behavior across the tree. Reuse a local PortGroup only for truly shared packaging behavior; keep application-specific logic with its port.

## Executable Helpers

Install executable helpers with mode `0755`, then replace template tokens in the staged copy. `www/collie/Portfile` installs `files/collie` to `${prefix}/bin/${name}` and replaces `@@PREFIX@@` and `@@NAME@@`. `www/unblock-netease-music/Portfile` similarly installs two small launch helpers into its isolated runtime.

For new nontrivial Bash helpers, follow `www/collie/files/collie`:

- Use a Bash shebang because the scripts rely on Bash syntax.
- Enable `set -euo pipefail`.
- Quote expansions and preserve argument boundaries with arrays and `"$@"`.
- Send usage and errors to stderr and return distinct usage/failure codes where useful.
- End dispatching paths with `exec` when the helper should become the managed process.

Existing minimal wrappers do not all use strict mode; improve a touched wrapper only when doing so preserves its runtime contract. Always run `bash -n`; run `shellcheck` and justify narrow suppressions next to the affected line.

## Patch Files

Store patches in the port’s `files/` directory with descriptive `patch-*.diff` names. Keep standard unified-diff headers and upstream-relative paths, as in:

- `devel/grok2api/files/patch-disable-2xx-account-cooldown.diff`
- `net/aria2-custom/files/patch-src-SimpleRandomizer.cc.diff`
- `archivers/tarix/files/patch-src_fuse_rofs.c.diff`

Declare unconditional patches with `patchfiles`; use `patchfiles-append` inside the relevant variant or subport condition for conditional patches. Keep patches minimal—only the upstream lines needed for the packaging behavior—and explain the non-obvious reason in the Portfile next to the declaration.

When changing a patch without changing the upstream version, increment the port’s `revision`. Verify it against a freshly extracted matching source through the MacPorts patch phase; a syntactically valid diff can still target stale context.

Use `reinplace` for small, transparent substitutions tied to the current source. Use a patch file when context makes the change reviewable, the edit spans multiple lines/files, or it should be easy to compare with an upstream commit.

## Configurations, Completions, and Replacement Source

Install ordinary assets with mode `0644` and create destination directories first. Current examples include:

- shell completions and docs in `net/you-get/Portfile` and `www/caddy-custom/Portfile`;
- Vim detection files and legacy replacement C source in `sysutils/tmux-custom/Portfile`;
- example configs in `net/cdns/Portfile` and `devel/grok2api/Portfile`.

Keep immutable examples below `${prefix}/share/examples/<name>` or as `.example` files under `${prefix}/etc/<name>`. Initialize live configuration only in `post-activate`, guarded by `file exists`, so upgrades do not erase operator changes.

Replacement source such as `sysutils/tmux-custom/files/osdep-darwin.8.c` must be selected inside the exact platform condition that needs it; do not apply legacy assets globally.
