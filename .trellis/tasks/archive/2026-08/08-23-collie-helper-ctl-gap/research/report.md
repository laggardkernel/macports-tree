# collie helper vs collie-ctl.sh

Sources:

- Local helper: `www/collie/files/collie` (rev 1, after web-push)
- Local packaging: `www/collie/Portfile`, `www/collie/README.md`, both plists
- Upstream control script: https://github.com/AltanS/collie/blob/main/scripts/collie-ctl.sh (v0.32.0, 1194 lines)
- Upstream plugin actions: `herdr-plugin.toml`
- Upstream Variant C: `DEPLOYMENT.md` — reverse proxy as the only front door

This port is Variant C: `COLLIE_SKIP_SERVE=1` in both plists, loopback bind, operator-owned reverse proxy, not a Herdr plugin.

## What the local helper is today

`www/collie/files/collie` is a destrooted `${prefix}/bin/collie`. Dispatch:

| Invocation | Behavior |
| --- | --- |
| `collie [--env-file PATH] [bridge-args…]` | `bun run --no-install ${prefix}/share/collie/bridge/index.ts` |
| `collie --env-file PATH push-keys […]` | `scripts/push-keys.ts` |
| `collie [--env-file PATH] push-test […]` | `scripts/push-test.ts` |

The default path is upstream `_exec-bridge`: the process launchd supervises. `--env-file` is the stand-in for sourcing `<config-dir>/.env`. `NODE_PATH` points at `${prefix}/share/collie/node_modules`.

Supervision is not in the helper. The system daemon is `org.macports.collie`; the user agent is an uninstalled template `local.macports.collie`. Operators use `port load` / `port unload`, or `launchctl` on a copied user plist.

## Full collie-ctl.sh verb map

Usage line (script `*)` branch):

`start|stop|restart|uninstall|update|version|push-keys|push-test|build|serve|unserve|status|url|qr|logs`

Internal: `_apply-update`, `_exec-bridge`.

Herdr plugin actions (`herdr-plugin.toml`) are a subset: `start`, `stop`, `restart`, `uninstall`, `update`, `update-major`, `url`, `status`, `version`, `push-keys`, `push-test`. Script-only: `build`, `serve`, `unserve`, `qr`, `logs`, plus the two internals.

## Classification under this port's constraints

Constraints that decide the table:

1. **Not a Herdr plugin.** No `PLUGIN_ROOT` git checkout, no `herdr.collie` LaunchAgent written by the script, no `herdr plugin config-dir`, no `herdr plugin link`, no `herdr-plugin.toml` in destroot.
2. **Reverse-proxy only.** Both plists set `COLLIE_SKIP_SERVE=1`. Upstream `cmd_serve` then refuses `tailscale serve` and tells the operator the bridge is loopback-only. Ingress is not Collie's job.
3. **MacPorts owns install/build/upgrade/uninstall.** Vite `web/dist` and `bun install --production` run in the Portfile `build` phase. Files land under `${prefix}/share/collie/`.

| Verb | Upstream job | Keep / adapt / drop |
| --- | --- | --- |
| `_exec-bridge` | Process launchd watches | **Already the default.** |
| `push-keys` | Write VAPID pair into the resolved `.env` | **Already adapted** (`--env-file` is the path). |
| `push-test` | One-shot Web Push | **Already adapted.** |
| `start` / `stop` / `restart` | Write + bootstrap systemd user unit or `herdr.collie` agent; then `cmd_serve`; print banner | **Drop.** Would fight MacPorts launchd. `port load` / `port unload` (daemon) or `launchctl` (user template) already do this. |
| `uninstall` | Inverse of `start`: stop, unserve, delete unit/plist | **Drop.** `port uninstall`. |
| `update` / `update-major` / `_apply-update` | Advance a git checkout, rebuild, restart, maybe `herdr plugin link` | **Drop.** `port upgrade`. Destroot is not a git checkout. |
| `build` | Root + `web` `bun install`, typecheck, staged Vite swap | **Drop.** Portfile `build {}` already produces `web/dist`. |
| `serve` / `unserve` | Publish / tear down `tailscale serve` root mount | **Drop.** `COLLIE_SKIP_SERVE=1`. Upstream `cmd_serve` is a no-op plus leftover-mapping teardown. |
| `status` | Probe `127.0.0.1:$PORT`, print version, supervisor, local URL; under skip-serve print `proxy $COLLIE_PUBLIC_URL` | **Adapt.** This is the skip-serve-aware diagnostic. |
| `url` | Print `bridge_url()` (Tailscale MagicDNS, else loopback) | **Adapt, but not as-is.** Upstream `url` ignores `COLLIE_PUBLIC_URL`. Variant C should print that URL, falling back to loopback. |
| `qr` | Encode skip-serve `COLLIE_PUBLIC_URL` (or MagicDNS when serve is on) via `scripts/qr.ts` | **Adapt (optional).** Phone onboarding. Needs destroot of `scripts/qr.ts` and `qrcode-terminal`. |
| `version` | `web/dist/build-info.json`, else `herdr-plugin.toml` | **Adapt.** Destroot already has `web/dist`; fallback to the plugin manifest would miss. |
| `logs` | `journalctl --user` or `tail $CONFIG_DIR/collie.log` | **Defer.** Neither plist sets `StandardOutPath` / `StandardErrorPath`. `${prefix}/var/log/collie` is a keepdir with no writers. |

## The missing subcommand

**`status`.**

Reasons it is the gap, not `url`/`qr`/`start`:

- Upstream README lists `status` as the "is it actually working?" command. `start` and `status` share `print_status_banner`.
- Variant C (`DEPLOYMENT.md`) documents `COLLIE_PUBLIC_URL` as optional and "**shown in the collie-ctl.sh status banner**". That is the only place skip-serve surfaces the reverse-proxy URL in the "you'll actually use" action set. `url` still calls `bridge_url()`, which is MagicDNS.
- `qr` is skip-serve-correct (it encodes `COLLIE_PUBLIC_URL` or errors if unset) but is script-only, not a Herdr action, and needs an extra destroot + npm package.
- `start` is not missing in this layout: launchd already starts `_exec-bridge`. Copying `cmd_start` would reintroduce plugin-agent writing and `tailscale serve`.

What a MacPorts `status` should print, following skip-serve `print_status_banner`:

1. Loopback TCP probe on `COLLIE_PORT` (default 8787) — "running" vs "isn't answering".
2. Version from `${prefix}/share/collie/web/dist/build-info.json`.
3. `local http://127.0.0.1:$PORT`.
4. `proxy $COLLIE_PUBLIC_URL`, or a note to set it.
5. Supervisor line only if it can be told without pretending we own `herdr.collie`: e.g. `launchctl print system/org.macports.collie` / the user label, else omit.

## Adaptation notes (if we implement)

- Reuse `--env-file` for `COLLIE_PORT` / `COLLIE_PUBLIC_URL` / VAPID, same as push.
- Do **not** copy `bridge_url()` / `self_dnsname()` / `tailnet_inbound_blocked()` — those are serve-mode.
- `url` should be the one-line form of the status `proxy` (or local) line, not MagicDNS.
- `qr` is only worth destrooting if we also ship `qrcode-terminal`. Root `bun install --production` currently exists for `web-push`; adding a QR dep is a packaging decision, not a helper-dispatch decision.
- `version` is a 10-line subset of `status` and does not need Herdr.
- Do not wrap `port load`/`unload` as `collie start`/`stop`. Two supervisors (MacPorts daemon vs helper-written agent) is how the plugin install and this port would collide on a machine that also has `herdr plugin install`.

## Evidence anchors

- Helper dispatch: `www/collie/files/collie:99-113`
- Skip-serve in both plists: `COLLIE_SKIP_SERVE=1`
- Destroot scripts: Portfile copies only `push-keys.ts` and `push-test.ts`
- Upstream dispatch: `collie-ctl.sh` case at end (`start`…`logs`)
- Skip-serve banner: `print_status_banner` `proxy` branch
- Skip-serve QR: `cmd_qr` uses `COLLIE_PUBLIC_URL`
- Skip-serve serve: `cmd_serve` returns after teardown + skip message
- `_exec-bridge`: launchd `ProgramArguments` in upstream `write_agent`
