# Cross-Layer Packaging Guide

Use this guide when a change affects more than one MacPorts phase or crosses from a Portfile into bundled/runtime files.

## Trace the Complete Path

For each changed artifact, write down:

1. **Source** — upstream archive/commit or `${filespath}` template.
2. **Preparation** — extract, patch, configure, and build transformations.
3. **Staged destination** — path under `${destroot}`.
4. **Final installed path** — the same path without `${destroot}`.
5. **Activation behavior** — first-run config/data creation that must preserve existing state.
6. **Runtime consumer** — command, plist, symlink, config, or user note that references the final path.

`www/collie/Portfile` is a complete example: Bun creates web output and runtime modules, `destroot` copies them under `${prefix}/share/collie`, a tokenized wrapper is installed under `${prefix}/bin`, a plist calls that wrapper, state directories are created, and notes explain user configuration.

## Path Questions

- Does every write in `destroot`/`post-destroot` include `${destroot}`?
- Do symlink targets and embedded runtime paths omit `${destroot}`?
- Does every plist `ProgramArguments`, `WorkingDirectory`, config, and log path exist after installation/activation?
- If `${name}`, `${subport}`, and `${orig_name}` differ, which one belongs in each label, directory, executable, and configuration path?
- Is an example config immutable while the live config remains operator-owned?

## Phase and State Questions

- Is source modification complete before build?
- Does a custom phase accidentally erase behavior from a loaded PortGroup?
- Are language package-manager operations done during build rather than activation?
- Does `post-activate` guard every mutable copy/directory with `file exists`?
- Does an upgrade preserve secrets, local config, and accumulated data?
- Does a service start only after all referenced paths are available?

## Change Propagation

When one value changes, search all layers before editing:

```sh
rg 'old-name|@@TOKEN@@|old/path' .
```

Typical propagation sets:

- Port/subport name → plist label/directory, symlink, notes, conflicts, service commands.
- Executable name → `depends_run`, destroot path, wrapper, plist `ProgramArguments`.
- Config/data path → example rewrites, `post-activate`, plist arguments/working directory, notes.
- PortGroup option → group default/procedure and every consuming Portfile.
- Upstream source → version/revision, source directory, patches, build flags, livecheck.

## Verification Questions

- Did the affected Portfile lint without new findings?
- Did all subports and PortGroup consumers parse in a full temporary index?
- Were plists rendered before validation where needed?
- Were shell helper syntax, dispatch, and argument forwarding exercised?
- Was system-level install/service testing appropriate and performed? If not, is that limitation stated?
