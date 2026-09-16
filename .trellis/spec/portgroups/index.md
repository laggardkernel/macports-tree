# Local PortGroup Guidelines

Use this layer for `_resources/port1.0/group/*.tcl` and for Portfiles that consume those local groups.

## Pre-Development Checklist

- [ ] Read [authoring and compatibility](./authoring-and-compatibility.md).
- [ ] Identify every consumer with `rg 'PortGroup +<name> 1\.0' -g Portfile`.
- [ ] Read the upstream PortGroup(s) loaded or intentionally overridden by the local group.
- [ ] Decide whether behavior belongs in shared defaults or remains specific to one Portfile.

## Current Local PortGroups

| Group | Responsibility | Current consumers |
| --- | --- | --- |
| `venv 1.0` | Build/install a Python virtual environment under `${prefix}/libexec/${name}` and expose console scripts | `net/you-get`, `sysutils/rime-wanxiang-update` |
| `node_venv 1.0` | Build/install a global npm layout under `${prefix}/libexec/${name}` and expose console scripts | `devel/markdownlint-cli`, `devel/paseo-server`, `www/unblock-netease-music` |
| `ruby_venv 1.0` | Build/install a gem-owned runtime under `${prefix}/libexec/${name}` | `sysutils/lunchy` |
| `lkutil 1.0` | Generate environment-setting executable wrappers | `sysutils/lunchy` |

## Quality Check

- [ ] Existing option names/defaults remain compatible unless all consumers are intentionally migrated.
- [ ] Defaults that depend on consuming Portfile values are evaluated lazily or in a registered callback.
- [ ] Staged paths include `${destroot}`; runtime symlink/wrapper targets do not.
- [ ] All consumers pass a `portindex -e` parse and their `port lint --nitpick` output was reviewed.
- [ ] The PortGroup’s behavior is not duplicated in consumer Portfiles.
