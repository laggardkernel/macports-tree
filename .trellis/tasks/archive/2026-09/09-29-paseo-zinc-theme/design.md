# Design: paseo-server git-source Zinc theme

## Boundary

Switch `devel/paseo-server` from a published CLI tarball to the `v0.10.1` GitHub archive, patch `darkTheme` to Zinc tokens, then build/install like upstream Docker into the existing `node_venv` prefix layout.

Do not change `node_venv-1.0.tcl`, launchd plists, or Appearance UI code beyond the `darkTheme` assignment.

## Source and patch

1. `PortGroup github 1.0` then `node_venv 1.0`. Set `name paseo-server` before `github.setup getpaseo paseo 0.10.1 v` so the port name is not `paseo`.
2. `github.tarball_from archive`. After npm PortGroup load, restore archive extract (`extract.suffix .tar.gz` and `extract.only` like `www/unblock-netease-music/Portfile`). npm 1.0 otherwise sets `extract.suffix .tgz` and `extract.only` empty.
3. `patchfiles patch-dark-theme-zinc.diff` against `packages/app/src/styles/theme.ts`:

   `buildDarkTheme(paseoDarkColors)` → `buildDarkTheme(zincDarkColors)` for `darkTheme`.

   Unistyles name stays `dark`, so System adaptive dark is Zinc. Explicit Zinc stays `darkZinc`.
4. `post-patch`: delete `package.json` `scripts.prepare` with Node (Docker does this). Lefthook needs `.git`. Keep `postinstall` (patch-package).

## Build and destroot

`node_venv` still owns destroot: build into `${node_venv.workpath_dir}`, rename that tree to `${destroot}${prefix}/libexec/${name}`, link `paseo-server`.

Replace default `build.cmd` (`npm install` of the distfile) with a `build {}` that mirrors Docker:

1. `ONNXRUNTIME_NODE_INSTALL=skip`
2. `npm ci` in `${worksrcpath}`
3. `npm pack --workspace=... --pack-destination ${workpath}/paseo-packs` in order: highlight, relay, protocol, client, plugin, server, cli. Server `prepack` runs `build:daemon-web-ui` (Expo web export) so the theme patch is compiled in.
4. `npm install -g --prefix=${node_venv.workpath_dir}` all packed tgz files.
5. Fail if `@getpaseo/server/dist/server/web-ui/index.html` is missing.
6. Existing `post-build` rename `bin/paseo` → `bin/paseo-server`.

Workspace packs install as sibling packages under `libexec/paseo-server/lib/node_modules/@getpaseo/`, not nested under `cli` as today. Runtime still resolves `@getpaseo/server` via npm.

## Compatibility

- Version stays `0.10.1`; `revision` 0 → 1.
- Keep GitHub releases livecheck regex that only matches stable `([0-9.]+)` (npm PortGroup would point at registry).
- Launchd, `var/lib/paseo-server`, notes unchanged.
- Users with `theme: "dark"` or `auto` get Zinc; `theme: "zinc"` unchanged.

## Rollback

Revert Portfile + delete the patch file; reinstall from `@getpaseo/cli` tarball.

## Risks

- Heavy build: full monorepo `npm ci` + Expo export. Needs network in build (already true for the npm tarball port).
- `npm pack` / `prepack` order must match Docker or server web-ui / workspace deps fail.
- `node-pty` native compile same as today.
- New `*.diff` is gitignored until `git add -f`.
