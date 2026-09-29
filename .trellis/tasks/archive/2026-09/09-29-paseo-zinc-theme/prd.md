# paseo-server git-source Zinc theme

## Goal

Package `devel/paseo-server` from the Paseo GitHub archive and apply a one-line TypeScript patch so Appearance → Dark and System (OS dark) use Zinc, without rewriting the installed minified web bundle.

## User value

OS dark / System follows Zinc. Upgrades rebase a source `patch-*.diff` instead of hashed `index-*.js` markers.

## Confirmed facts

- Current port installs `@getpaseo/cli@0.10.1` via `node_venv 1.0`. Theme source is not in that tarball.
- Unistyles adaptive System pairs registry keys `light` and `dark` only. Zinc is `darkZinc` unless the `dark` slot is Zinc tokens.
- `packages/app/src/styles/theme.ts` currently `export const darkTheme = buildDarkTheme(paseoDarkColors)`. `THEME_OPTIONS` `dark` entry uses `darkTheme`. Changing that builder argument is enough for Dark and System.
- Upstream Docker (`docker/base/Dockerfile` at v0.10.1) builds from git: delete `scripts.prepare` (lefthook), `npm ci`, `npm pack` workspace packages (server `prepack` runs `build:daemon-web-ui`), `npm install -g` the packed tgz files.
- GitHub archive includes `package-lock.json`. `prepare: lefthook install` fails without `.git`.
- `www/unblock-netease-music/Portfile` is the tree pattern for `github 1.0` + `node_venv 1.0`: revert npm `extract.suffix` / `extract.only`, custom `build`.
- Bundle rewrite, Teal variant, and Option B (runtime swap) are rejected.

## Requirements

- **R1.** Fetch Paseo GitHub archive for tagged `0.10.1`.
- **R2.** Apply `files/patch-*.diff` in the MacPorts patch phase targeting `packages/app/src/styles/theme.ts`.
- **R3.** Build daemon + web UI from that tree (Docker workspace-pack path), then install into the existing `node_venv` layout. Rename `paseo` → `paseo-server`.
- **R4.** Unistyles `dark` uses Zinc tokens. Light stays default Light. Named Zinc variant stays (`darkZinc`).
- **R5.** Keep launchd plist, `PASEO_HOME` notes, and stable-only livecheck. Do not package desktop/iOS/Android.

## Out of scope

- Minified `index-<hash>.js` rewrite.
- Teal picker row / extra i18n.
- Option B restore-path in `appearance/provider.tsx`.
- Electron, Expo native clients, website.
- Changing `node_venv` PortGroup.

## Acceptance criteria

- [ ] **AC1.** Source identity is GitHub archive (`github.setup` / `github.tarball_from archive`), not `@getpaseo/cli` npm distfile.
- [ ] **AC2.** Theme change is `files/patch-dark-theme-zinc.diff` on TypeScript, declared with `patchfiles`.
- [ ] **AC3.** Build produces web UI via server prepack / `build:daemon-web-ui`, not a bundle `reinplace`.
- [ ] **AC4.** Light is default Light; Dark and System (OS dark) are Zinc; Zinc remains selectable.
- [ ] **AC5.** `paseo-server` binary, launchd plist, and notes remain usable.
- [ ] **AC6.** `port lint --nitpick` inspected; full-tree `portindex -e` parse succeeds; `revision` incremented (version unchanged).
- [ ] **AC7.** Patch applies to a fresh extract of the selected archive.

## Decisions

- Mapping: Option A only (no Teal).
- Packaging: git archive + source patch, not npm tarball + bundle edit.
- Keep implementation unstaged for operator review; new `*.diff` may need `git add -f` because of root `.gitignore`.
