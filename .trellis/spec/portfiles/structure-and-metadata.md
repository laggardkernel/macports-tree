# Portfile Structure and Metadata

## Placement and Language

A port lives at `<primary-category>/<port-name>/Portfile`. Examples include `net/sing-box-ref1nd/Portfile`, `sysutils/tmux-custom/Portfile`, and `www/collie/Portfile`. Keep port-only assets in the sibling `files/` directory.

Portfiles are Tcl. Start new Portfiles with the repository’s modeline:

```tcl
# -*- coding: utf-8; mode: tcl; tab-width: 4; indent-tabs-mode: nil; c-basic-offset: 4 -*- vim:fenc=utf-8:ft=tcl:et:sw=4:ts=4:sts=4
```

Follow `.editorconfig`: four-space indentation for `Portfile` and `*.tcl`, spaces rather than tabs, LF endings, trimmed trailing whitespace, and a final newline. Align top-level option values in the style of `www/caddy-custom/Portfile`; indent continued values by four more spaces.

## Declaration Order

Use the repository’s common reading order, adapting it when a PortGroup establishes `name` or `version`:

1. `PortSystem` and `PortGroup` declarations.
2. Source identity: `name`, `github.setup`, `go.setup`, `version`, subports.
3. `revision`, conflicts, categories/platform/architecture, license, maintainers.
4. Description, long description, homepage.
5. Fetch/checksum/livecheck settings.
6. Dependencies, configure/build settings, phases, variants, service setup, notes.

Representative compact ports are `net/v2dat/Portfile` and `net/mkcert-custom/Portfile`. More complex examples are `devel/grok2api/Portfile` and `sysutils/tmux-custom/Portfile`.

## Source and Version Metadata

Prefer the relevant standard PortGroup instead of rebuilding its source logic:

- `PortGroup github 1.0` with `github.setup` and `github.tarball_from`, as in `archivers/tarix/Portfile`.
- `PortGroup golang 1.0` with `go.setup`, as in `net/sing-box-ref1nd/Portfile`.
- `PortGroup python 1.0`, optionally with local `venv 1.0`, as in `net/you-get/Portfile`.
- `PortGroup node_venv 1.0` or `ruby_venv 1.0` for the repository’s isolated language-runtime layouts.

Use explicit `name` and `version` when the source does not fit a source PortGroup, as in `net/ca-certificates/Portfile`.

The current tree intentionally sets `checksum.skip yes` (or `true`) for every port, and most licenses include `Nomirror`. Preserve that local policy when adding or updating ports unless the maintainer explicitly changes it; do not silently introduce a different mirroring or checksum policy in one port.

## Revision Rule

- Reset `revision` to `0` when the upstream version or tracked source commit changes. Commit `7055133` is the repeated version-bump example.
- Increment `revision` for packaging behavior changes while the upstream version stays the same. Commit `9b3a8e1` increments Collie’s revision when adding installed runtime dependencies and helper assets.
- Give each stable/development subport its own `revision` in the matching conditional block, as in `devel/grok2api/Portfile` and `net/sing-box-ref1nd/Portfile`.

## Categories and Platform Metadata

The containing directory should match the first entry in `categories`. This matters to `port lint --nitpick`; `net/mkcert-custom/Portfile` currently demonstrates the pre-existing error produced when the primary category and directory differ.

Use `supported_archs noarch` only when installed output is architecture-independent. Use `platforms any` when the port genuinely works outside Darwin; omitting `platforms` already means Darwin in this tree, and the nitpick linter warns about redundant `platforms darwin` lines.

## Livecheck

Use the simplest livecheck that matches the source:

- Keep the GitHub PortGroup default or narrow `github.livecheck.regex` for ordinary tags (`www/collie/Portfile`).
- Use a custom regex for nonstandard tag/version formats (`net/sing-box-ref1nd/Portfile`).
- For commit-tracking development subports, set `livecheck.type git`, `livecheck.url ${git.url}`, and compare `livecheck.version` with the full source commit (`devel/grok2api/Portfile`, `sysutils/tmux-custom/Portfile`).

Keep livecheck definitions inside the same subport branch as the source identity they track. Do not compare a shortened display `version` against a full Git commit hash.

## Comments and Notes

Comments should explain packaging constraints that are not obvious from Tcl, such as why `go.offline_build` is disabled or why a raw launchd plist replaces daemondo. Keep user-facing setup, file paths, load/unload commands, and operational warnings in `notes`, as shown by `devel/grok2api/Portfile` and `www/collie/Portfile`.
