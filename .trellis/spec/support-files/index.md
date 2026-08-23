# Bundled Support-File Guidelines

Use this layer for `<category>/<port>/files/` assets and the Portfile code that installs or applies them.

## Pre-Development Checklist

- [ ] Read [launchd services](./launchd-services.md) for plist or daemon packaging.
- [ ] Read [scripts, patches, and assets](./scripts-patches-and-assets.md) for shell helpers, diffs, configs, Vim files, or replacement source.
- [ ] Trace every changed asset from `${filespath}` through the staged `${destroot}` destination to its final installed/runtime path.
- [ ] Decide whether the package behavior changed without an upstream version change; if so, increment `revision`.

## Quality Check

- [ ] Every `@@TOKEN@@` in a bundled template is replaced in the staged copy by the Portfile.
- [ ] Immutable assets are installed in `destroot`; mutable configuration/state is initialized without overwriting existing files in `post-activate`.
- [ ] File modes match the asset: executable helper `0755`, ordinary plist/config/doc/patch input `0644`.
- [ ] Plists are validated after rendering structural placeholders; shell files pass `bash -n` and `shellcheck` where available.
- [ ] Patches name the upstream path clearly and are declared in `patchfiles`/`patchfiles-append` under the right variant/subport condition.
- [ ] The Portfile and all related support files are reviewed as one change.
