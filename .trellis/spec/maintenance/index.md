# Maintenance and Verification Guidelines

Use this layer for version updates, livecheck changes, generated indexes, and validation of any packaging change.

## Pre-Development Checklist

- [ ] Read [updates and generated indexes](./updates-and-indexes.md) for version/revision/livecheck policy.
- [ ] Read [verification](./verification.md) and select checks based on the files and shared behavior touched.
- [ ] Capture the pre-existing lint baseline for the affected port so new findings can be distinguished from existing ones.

## Guides

| Guide | Scope |
| --- | --- |
| [Updates and Indexes](./updates-and-indexes.md) | Source updates, packaging revisions, livecheck, ignored generated files, force-adding new ignored source patterns |
| [Verification](./verification.md) | Port lint, full-tree parse, plist/shell/patch checks, consumer matrix |

## Quality Check

- [ ] Revision handling matches whether the source version changed.
- [ ] `port lint --nitpick` text was reviewed for every affected port.
- [ ] The whole tree parses into a temporary PortIndex with zero failed ports.
- [ ] Local PortGroup changes were checked against every consumer.
- [ ] Plists, executable helpers, and patches received their format-specific checks.
- [ ] `PortIndex`, `PortIndex.quick`, and `*/*/work` are not included in the change.
- [ ] Newly added `Portfile`, `*.tcl`, `*.diff`, or `*.patch` sources are actually staged despite repository ignore rules.
