# MacPorts Overlay Development Specs

This repository is a single MacPorts overlay. Its source is organized by packaging concern rather than application frontend/backend layers.

## Spec Layers

| Layer | Use it when changing |
| --- | --- |
| [Portfiles](./portfiles/index.md) | A `<category>/<port>/Portfile`, dependency, variant, build phase, install layout, or activation behavior |
| [PortGroups](./portgroups/index.md) | Shared Tcl under `_resources/port1.0/group/` or a Portfile that consumes a local PortGroup |
| [Support Files](./support-files/index.md) | A port’s `files/` directory: launchd plist, shell helper, patch, config, or other installed asset |
| [Maintenance](./maintenance/index.md) | Version/revision updates, livecheck, linting, full-tree parsing, or generated indexes |
| [Shared Guides](./guides/index.md) | A change crossing Portfile phases and support files, or a proposed reusable helper |

## Repository Boundaries

- Port definitions live at `<category>/<port>/Portfile`; the primary `categories` value should agree with the containing top-level directory.
- Files used only by one port live at `<category>/<port>/files/` and are installed or applied explicitly by that Portfile.
- Reusable packaging behavior lives under `_resources/port1.0/group/<name>-1.0.tcl` and is loaded with `PortGroup <name> 1.0`.
- `PortIndex` and `PortIndex.quick` are generated local artifacts ignored by `.gitignore`; regenerate them for local use, but do not edit or commit them.

The concrete inventory and bootstrap assumptions are recorded in `.trellis/tasks/00-bootstrap-guidelines/research/repository-analysis.md`.
