# Portfile Guidelines

Use this layer for every `<category>/<port>/Portfile` change.

## Pre-Development Checklist

- [ ] Read [structure and metadata](./structure-and-metadata.md).
- [ ] Read [phases, dependencies, and variants](./phases-dependencies-and-variants.md).
- [ ] If `files/` is involved, also read [support-file guidelines](../support-files/index.md).
- [ ] If using a local PortGroup, read [PortGroup guidelines](../portgroups/index.md) and inspect all of that group’s consumers.
- [ ] Determine whether the change is an upstream version update or a packaging-only change so `revision` is handled correctly.

## Guides

| Guide | Scope |
| --- | --- |
| [Structure and Metadata](./structure-and-metadata.md) | Directory placement, Tcl formatting, metadata, source setup, revision, livecheck |
| [Phases, Dependencies, and Variants](./phases-dependencies-and-variants.md) | MacPorts phase overrides, dependency forms, destroot boundaries, activation, variants and subports |

## Quality Check

- [ ] The Portfile parses and `port lint --nitpick` output was inspected, not merely checked for exit status.
- [ ] A version bump resets `revision` to `0`; a packaging-only change increments it.
- [ ] Every `${filespath}` reference has a corresponding bundled file and every new bundled file is referenced.
- [ ] Build and install paths consistently use `${worksrcpath}`, `${workpath}`, `${destroot}`, and `${prefix}`.
- [ ] User-owned configuration or state is not overwritten during activation.
- [ ] Related support files and generated artifacts were validated with [maintenance checks](../maintenance/verification.md).
