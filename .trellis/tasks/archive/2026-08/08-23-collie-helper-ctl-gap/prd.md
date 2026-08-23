# Adapt collie helper from collie-ctl.sh

## Goal

Operators of this MacPorts collie port can run the bridge and the Variant C diagnostics (`status`, `url`, `version`, `qr`) from `${prefix}/bin/collie`, without a Herdr plugin or upstream `collie-ctl.sh`.

## Background

This port is Collie Variant C: loopback bridge, `COLLIE_SKIP_SERVE=1`, operator-owned reverse proxy. Destroot is `${prefix}/share/collie/`. Launchd supervises the helper.

`9b3a8e1` adapted `push-keys` and `push-test` plus `--env-file`. The helper's implicit default used to exec the bridge (upstream `_exec-bridge`). That default is now an explicit `bridge` subcommand so diagnostics cannot collide with bridge-args.

Lifecycle verbs (`start`/`stop`/`update`/`build`/`serve`) stay with MacPorts and the proxy.

## Requirements

- **R1.** `research/report.md` maps every upstream verb. Evidence for the gap is `status`.
- **R2.** `collie status` probes `127.0.0.1:${COLLIE_PORT:-8787}`, prints the destrooted bundle version, the loopback URL, and `COLLIE_PUBLIC_URL` (or a note that it is unset). No `tailscale`, no LaunchAgent writes.
- **R3.** Variant C extras:
  - `url` prints `COLLIE_PUBLIC_URL` if set, else the loopback URL — not MagicDNS.
  - `version` reads `${prefix}/share/collie/web/dist/build-info.json`.
  - `qr` destroots `scripts/qr.ts`, requires `COLLIE_PUBLIC_URL`, and runs it with the destrooted `qrcode-terminal`.
- **R4.** Do not add `start`/`stop`/`restart`/`uninstall`/`update`/`build`/`serve`/`unserve`.
- **R5.** The former default is `collie bridge`. Bare `collie` prints usage and exits 2. Both plists pass `bridge` in `ProgramArguments`.

## Acceptance Criteria

- [x] **AC1:** `research/report.md` maps every upstream verb and identifies `status` as the gap. *(R1)*
- [x] **AC2:** `collie [--env-file PATH] status` reports running vs not-answering on the configured port and shows the reverse-proxy URL when `COLLIE_PUBLIC_URL` is set. *(R2)*
- [x] **AC3:** `url` / `version` / `qr` match R3; `collie --help` lists them; README documents Variant C usage. *(R3)*
- [x] **AC4:** helper dispatch has no start/stop/update/build/serve verbs. *(R4)*
- [x] **AC5:** `collie bridge` execs the Bun bridge; launchd plists include `bridge`; no-args `collie` is usage. *(R5)*

## Out of scope

- Treating this port as a Herdr plugin.
- Managed `tailscale serve` / `unserve`.
- Wrapping `port load`/`unload` as `collie start`/`stop`.
- `logs` until a plist writes a log file.

## Key decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Missing verb | `status` | Skip-serve-aware "is it up + public URL". |
| Adapt | `status`, `url` (PUBLIC_URL), `version`, `qr` | Operator diagnostics without install/ingress. |
| Bridge | explicit `collie bridge` | Stops unknown tokens from being bridge-args. |
| Drop | start/stop/restart/uninstall/update/build/serve/unserve | MacPorts + launchd + `COLLIE_SKIP_SERVE=1`. |
