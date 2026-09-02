# Upgrade collie Portfile 0.36.1 to 1.2.0

## Goal

Ship AltanS/collie **1.2.0** from this tree so `port install collie` produces a working 1.x bridge and the upstream CLI. The 0.36 bash helper is not the product binary.

## User value

Operators get 1.x (compiled `bin/collie`, `_exec-bridge`, pair/pack/doctor, 1.1 UI) through MacPorts. A checksum-only bump of 0.36.1’s layout would install a tree our helper and plists cannot run.

## Background

- Current port: `www/collie`, `github.setup AltanS collie 0.36.1 v`. Helper: `www/collie/files/collie`. System plist: `files/org.macports.collie.plist` (`collie bridge`). User template: `files/local.macports.collie.plist`.
- 1.0.0 is the packaging rewrite; 1.1.0 was a small UI follow-up. Shipped tag is `v1.2.0`.
- Upstream supervisor argv is `<root>/bin/collie _exec-bridge`. There is no public `bridge` verb. Plugin root is marked by `herdr-plugin.toml`. `web/dist` is served from disk. `COLLIE_PLUGIN_ROOT` is required when the binary is not `<root>/bin/collie` (`bridge/root.ts`).
- Bun is build-only once `bin/collie` is compiled. Official artifacts are `macos-arm64` + `linux-x64`; Intel Macs compile from source.
- Default mux remains `herdr` if `COLLIE_MUX` is unset. Device pairing is off until `collie pair`.
- Helper vs 1.x: `research/helper-vs-1.x-cli.md`. Lost functions: arbitrary env **file** path, and `push-keys` writing that same caller-chosen file. 1.x always reads/writes `<configDir>/.env`.
- `.env` resolution: `research/exec-bridge-env.md`. Directory customizable via `HERDR_PLUGIN_CONFIG_DIR`. Filename locked to `.env`. `_exec-bridge` parses that file in `loadContext`; the bridge only reads `process.env`.
- `collie status` has **no** launchd-label flag. The `service` row is hardcoded to `gui/<uid>/herdr.collie` (plus `COLLIE_INSTANCE` suffix). It cannot name `org.macports.collie`. **Ignore that row.** Service checks stay `launchctl` / `port load`. The TCP probe in `status` is unused for this port’s ops.

## Requirements

- **R1** Build 1.2.0 from the GitHub archive: compile `bin/collie` and Vite `web/dist`.
- **R2** Stage a plugin root at `${prefix}/share/collie/` containing at least `bin/collie`, `web/dist/`, `herdr-plugin.toml`, and `package.json`. `${prefix}/bin/collie` is that compiled binary (symlink into the plugin root). Delete `www/collie/files/collie`.
- **R3** Keep the MacPorts **system** LaunchDaemon `org.macports.collie` and the disabled user LaunchAgent template. Both start `_exec-bridge`. Keep `COLLIE_HOST=127.0.0.1`, `COLLIE_PORT=8787`, `COLLIE_SKIP_SERVE=1`. System daemon keeps `COLLIE_STATE_DIR=${prefix}/var/lib/collie`.
- **R4** Supervised working directory is the plugin root (`${prefix}/share/collie`).
- **R5** Inject `COLLIE_PLUGIN_ROOT` and `HERDR_PLUGIN_CONFIG_DIR` on the system plist. Config file is always `<HERDR_PLUGIN_CONFIG_DIR>/.env`. Do not restore `--env-file` or shell-sourcing. Do not overwrite an existing `.env` on upgrade.
- **R6** Notes/README: migrate `~/.config/collie.env` → `<configDir>/.env`; `sudo port load/unload collie` (not `collie start`); `collie update` is not the MacPorts path; `collie pair` is optional; `collie status`’s `service` row is not authoritative for this port.
- **R7** Drop `supported_archs noarch` — a Bun-compiled executable is architecture-specific.

## Acceptance Criteria

- [x] **AC1** Port metadata is 1.2.0 (`revision 0`). Destroot contains `${prefix}/share/collie/bin/collie`, `${prefix}/share/collie/web/dist/index.html`, `${prefix}/share/collie/herdr-plugin.toml`, and `${prefix}/share/collie/package.json`.
- [x] **AC2** `${prefix}/bin/collie version` reports 1.2.0 from the served stamp without `www/collie/files/collie`.
- [x] **AC3** `${prefix}/bin/collie` is the upstream CLI (`_exec-bridge`, status, url, version, qr, push-keys, push-test, and the rest of 1.x). There is no `bridge` verb.
- [x] **AC4** Both plists invoke `_exec-bridge` with `COLLIE_PLUGIN_ROOT` set; the system plist also sets `HERDR_PLUGIN_CONFIG_DIR` and `COLLIE_STATE_DIR`. `plutil -lint` passes after token substitution.
- [x] **AC5** Notes document `.env` as `<configDir>/.env`, `port load` vs `collie start`, and that launchd/`port load` is how this port’s service is checked.
- [x] **AC6** `port lint --nitpick` for `www/collie` has no new findings attributable to this change; `www/collie/files/collie` is gone.

## Out of scope

- Teaching `collie status` about `org.macports.collie` (no upstream flag; ignored).
- Letting `collie start` own `~/Library/LaunchAgents/herdr.collie.plist` instead of `org.macports.collie`.
- Enabling `collie update` as the MacPorts upgrade path.
- Packaged defaults for tmux/zellij, pack federation, STT, or pairing (operator-opt-in).
- Restoring `--env-file` or shell `source` of the env file.
- Shipping official GitHub release tarballs instead of building from source.

## Decisions

| Item | Decision |
|---|---|
| Supervisor | Keep system LaunchDaemon `org.macports.collie` + `port load`. User template stays a disabled example. |
| `collie status` service row | Ignore. No launchd-name flag exists. Ops use `launchctl` / `port load`. |
| Product CLI | Upstream compiled `bin/collie`. Delete the bash helper. |
| Env file | `<HERDR_PLUGIN_CONFIG_DIR>/.env` only. No `--env-file`. |
