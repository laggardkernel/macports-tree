# PortGroup Authoring and Compatibility

## File and API Shape

Place a local group at `_resources/port1.0/group/<name>-1.0.tcl`; consumers load it with `PortGroup <name> 1.0`. Preserve the versioned filename and invocation together. A breaking option/default contract should not be hidden behind an unchanged PortGroup version.

Use the common Portfile Tcl modeline and four-space indentation. Keep namespaced state and procedures under the group name where possible:

```tcl
namespace eval venv {
    set pkg_extra_str ""
}
```

The existing groups expose options such as `venv.pkg_path`, `node_venv.console_scripts`, and `ruby_venv.relative_dir`. Follow `<group>.<option>` naming for new public options. Utility-only procedures in `lkutil-1.0.tcl` retain the `lkutil_` prefix because that group predates namespaced APIs.

## Defaults and Evaluation Timing

Use MacPorts `default` for values that consumers may override. Brace expressions that must be evaluated later, for example:

```tcl
default venv.workpath_dir {${workpath}/${venv.relative_dir}}
default build.cmd {[venv_get_defaults build_cmd]}
```

This delayed evaluation is required when a default depends on `name`, `workpath`, options set by the consuming Portfile, or another PortGroup. Do not eagerly `set` such values while the group is being sourced.

Use `port::register_callback` when defaults or dependencies must be finalized after the Portfile has loaded. `venv::add_port_actions`, `node_venv::add_port_actions`, and `ruby_venv::add_port_actions` establish console-script defaults this way. `venv` also appends its versioned pip dependency in the callback.

The warnings in `_resources/port1.0/group/venv-1.0.tcl` and `node_venv-1.0.tcl` are contracts: appending to an option can trigger its read trace, so list defaults and dependent values must remain delayed.

## Interacting With Upstream PortGroups

Local groups intentionally layer on MacPorts groups:

- `venv 1.0` loads `python 1.0`, then neutralizes Python PortGroup build/destroot defaults it replaces.
- `node_venv 1.0` loads `npm 1.0`, reuses its dependency declarations, and restores the normal build procedure before defining `build.cmd`.

When upstream PortGroup behavior changes, compare its current implementation before adjusting the local override. Do not remove a seemingly unusual `default`, `ditem_key`, callback, or phase reset without checking why the upstream group introduced the behavior.

## Build and Destroot Ownership

A runtime-layout PortGroup may own the complete build and `destroot` phases. Its consumers should add only package-specific pre/post hooks.

The current virtual-environment groups follow this shape:

1. Build into `${workpath}/<relative-dir>`.
2. Move the completed tree to `${destroot}${prefix}/<relative-dir>`.
3. Normalize ownership to `${install.user}:${install.group}` within the staged tree.
4. Link selected console scripts from the staged `${prefix}/bin` into the final runtime tree.

Keep `${destroot}` out of symlink targets and generated wrapper targets: those references must resolve after installation.

## Shared-Behavior Threshold

Search before adding shared code. Put behavior in a PortGroup when it defines a reusable phase/default contract for multiple ports. Keep a one-port install detail in that Portfile. `lkutil 1.0` is justified by reusable wrapper generation; the custom Collie wrapper remains in `www/collie/files/collie` because its command behavior is application-specific.

Avoid adding knobs for hypothetical consumers. Add the smallest option set required by current Portfiles and document each public option near its declaration.

## Verification Scope

A local PortGroup change is cross-port even when only one `.tcl` file changes. At minimum:

```sh
rg 'PortGroup +venv 1\.0' -g Portfile
```

Then run `port lint --nitpick` in every listed port directory and run a full temporary `portindex -e` parse using the command in `../maintenance/verification.md`. Inspect lint text because the installed linter currently exits successfully even when it reports errors.
