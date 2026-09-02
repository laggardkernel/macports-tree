# Research: helper vs 1.x CLI

- Query: functions lost when replacing `www/collie/files/collie` with upstream 1.2.0 `bin/collie`
- Scope: mixed (local helper + upstream 1.x CLI; sources read at v1.1.0)
- Date: 2026-09-02

Helper: `www/collie/files/collie` (MacPorts bash dispatcher).
Upstream: AltanS/collie v1.1.0 `cli/program.ts`, `cli/lifecycle.ts`, `cli/qr.ts`, `cli/push-keys.ts`, `cli/push.ts`, `cli/context.ts`, `bridge/version.ts`.

Spelling of verbs/flags is ignored. Classification is about **capabilities**.

## Findings

### Files Found

| File Path | Description |
|---|---|
| `www/collie/files/collie` | Current MacPorts helper |
| `www/collie/Portfile` | Installs helper as `${prefix}/bin/collie`; copies `scripts/{push-keys,push-test,qr}.ts` |
| `www/collie/files/org.macports.collie.plist` | System LaunchDaemon: `collie bridge` |
| `www/collie/files/local.macports.collie.plist` | User LaunchAgent template: `collie bridge` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/program.ts | 1.x verb table |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/lifecycle.ts | `_exec-bridge`, `status`, `url` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/qr.ts | `qr` URL policy |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/push-keys.ts | VAPID writer |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/push.ts | `push-test` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/context.ts | `.env` merge; no `--env-file` |
| https://github.com/AltanS/collie/blob/v1.1.0/bridge/version.ts | version stamp |

### Verdict table

| Helper capability | Verdict | 1.x still does it how |
|---|---|---|
| Load an **arbitrary env file path** for any verb (`--env-file PATH`, including names other than `.env`) | **LOST** | No `--env-file`. Only `<configDir>/.env`. Closest: `HERDR_PLUGIN_CONFIG_DIR` (a directory, file must be named `.env`). |
| Foreground bridge process (`collie bridge` → exec bun on `bridge/index.ts`) | **REPLACED** | Internal `collie _exec-bridge` imports `bridge/index.ts` **in this process**. Public verb is `start` (supervisor). No public `bridge` verb. |
| Status: TCP loopback probe | **KEPT** | `statusView` still TCP-probes the bind host/port. |
| Status: supervisor-aware “how is it running” | **KEPT** (new vs helper) | Extra `service` row via launchd/systemd/pidfile. Helper had no supervisor line. |
| `url`: `COLLIE_PUBLIC_URL` wins | **KEPT** | `configuredPublicUrl` then tailnet, then loopback-with-note. |
| `url`: silent loopback fallback when public URL unset | **REPLACED** | Fallback is tailnet URL, or `http://127.0.0.1:<port> (Tailscale name unavailable)` — not a bare loopback. |
| `qr`: refuse loopback; require a phone-reachable URL | **KEPT** | Same refusal. Under `COLLIE_SKIP_SERVE=1` still requires `COLLIE_PUBLIC_URL`. Without skip-serve, will encode the tailnet URL. |
| `push-keys`: generate VAPID + write into **caller-chosen file** | **LOST** | Always `join(configDir, ".env")`. Comment: “the verb takes no path”. |
| `push-keys`: generate VAPID into the install’s env | **KEPT** | `collie push-keys` / `collie push keys`. |
| `push-test`: one-off Web Push | **KEPT** | `collie push-test` / `collie push test`. |
| Version from `web/dist/build-info.json` (`version` + optional `sha`) | **KEPT** | Same file, same `version+sha` stamp; extra fallback to `herdr-plugin.toml`. |
| `NODE_PATH` + `bun run --no-install` | **REPLACED** | Compiled `bin/collie`. No bun wrapper, no `NODE_PATH`. |

---

### 1. Arbitrary `--env-file PATH` for any verb — **LOST**

Helper (`www/collie/files/collie`):

- Global option before the verb: `--env-file PATH` or `--env-file=PATH` (lines 10–17, 21–40).
- `source_env` (68–78): `set -a; . "$env_file"; set +a`. Any filename. Missing file is fatal.
- Used by `bridge`, `status`, `url`, `version`, `qr`, `push-test`. Optional except `push-keys`.

1.x `cli/program.ts`:

- Global flags: `--plain` (helpText L612), `--version`/`-V` rewritten to `version` (`normalizeArgv` L629–633). No `--env-file`.
- Verbs receive argv verbatim (`allowUnknownOption(true)` L686). No verb parses `--env-file`.
- Every verb that needs config calls `loadContext()` (`cli/deps.ts` `lifecycleDeps` L20–21; `pushDeps` L187–189).
- `loadContext` (`cli/context.ts` L477–517) always reads `join(configDir, ".env")` after `resolveConfigDir`. Filename is fixed.

Closest 1.x equivalent: set `HERDR_PLUGIN_CONFIG_DIR` to a **directory** whose file is named `.env`. That is a directory override, not an arbitrary file path. A MacPorts user with `~/.config/collie.env` (the README example) cannot pass that path to 1.x without a wrapper or a rename/symlink to `<dir>/.env`.

See `research/exec-bridge-env.md` for the exact discovery order.

---

### 2. Foreground bridge process — **REPLACED**

Helper `cmd_bridge` (140–143):

```bash
source_env
run_bun "${share}/bridge/index.ts" "$@"
```

`run_bun` is `exec "${prefix}/bin/bun" run --no-install "$@"`. Launchd watches that bun pid. Both plists use `ProgramArguments = collie, bridge`.

1.x has **no** public `bridge` verb (`COMMANDS` in `cli/program.ts` L281–585: `start`, `stop`, `restart`, … `_exec-bridge`, …).

Replacement: internal `_exec-bridge` (`program.ts` L303–308, `lifecycle.ts` `cmdExecBridge` L483–499):

- Comment: launchd watches the pid it spawned; a wrapper would make KeepAlive guard the wrapper. “the bridge runs IN THIS PROCESS after argv dispatch: no child.”
- Applies merged `.env` onto `process.env`, then `await import("../bridge/index.ts")`.
- Hidden from usage (`internal: true`) but still dispatchable.

Public 1.x path is `collie start`, which writes a user LaunchAgent / systemd unit whose `ExecStart` is `<root>/bin/collie _exec-bridge` (`cli/unit.ts` `bridgeCommand` L90–98). That is a **supervised daemon**, not “run the bridge in the foreground of this terminal” as a documented verb.

MacPorts today: system LaunchDaemon runs the helper’s `bridge` in the foreground of the launchd job. After dropping the helper, the plist must invoke `_exec-bridge` (or keep a one-line wrapper). `collie start` would write `~/Library/LaunchAgents/herdr.collie.plist`, which is **not** `org.macports.collie`.

---

### 3. Status: loopback probe vs supervisor-aware — **KEPT** (probe) + extra supervisor row

Helper `cmd_status` (145–162) + `bridge_ready` (117–124):

- One `/dev/tcp/127.0.0.1/${COLLIE_PORT:-8787}` connect (instant).
- Prints `✓ Collie is running · v…` or `⚠ Collie isn't answering on :PORT yet`.
- Rows: `local` = `http://127.0.0.1:PORT`; `proxy` = `COLLIE_PUBLIC_URL` or a set-it hint.
- No supervisor/pid line.

1.x `cmdStatus` (`lifecycle.ts` L431–445) → `statusView` (L547–595):

- TCP probe still decides the headline: `deps.ready(port, host)` = `waitReady` (`cli/sys.ts` L309–321), which polls `tcpProbe` up to 25 × 200 ms (~5 s). Host is `dialableBridgeHost` (not hardcoded 127.0.0.1; wildcard binds probe loopback).
- Headline text is the same shape: `✓ Collie is running · v${version}` / `⚠ Collie isn't answering on ${probedAddress} yet`.
- Extra `service` row (`serviceDescription` L505–532): systemd `is-active`, or `launchctl print gui/<uid>/herdr.collie`, or pidfile. MacPorts’ `org.macports.collie` **will not match** that label; the service line will say “not loaded” even when the MacPorts daemon is up. The TCP probe can still show “running”.
- URL rows: `local` from `localBridgeUrl`; under `COLLIE_SKIP_SERVE=1` a `proxy` row using `configuredPublicUrl` (same idea as the helper). Otherwise a `tailnet` row.

`cli/sys.ts` L281–284: “Is the bridge up?” is a TCP connect, never `systemctl is-active`, because the unit goes active before bind.

---

### 4. `url`: `COLLIE_PUBLIC_URL` vs loopback fallback — **KEPT** win, **REPLACED** fallback

Helper `cmd_url` / `public_url` (92–98, 164–167):

- If `COLLIE_PUBLIC_URL` set → print it.
- Else → `http://127.0.0.1:${COLLIE_PORT:-8787}`.

1.x `cmdUrl` (`lifecycle.ts` L447–450) prints `bridgeUrl(exec, ctx)` (`cli/tailnet.ts` L157–162):

```
configuredPublicUrl(ctx.env) ?? bridgeUrlFrom(tailnetName(exec), serveMode, port, servePort)
```

- `configuredPublicUrl` (L84–88): trimmed `COLLIE_PUBLIC_URL`, trailing slashes stripped. **KEPT**.
- Else MagicDNS `https://<name>` / `http://<name>:<port>`.
- Else `http://127.0.0.1:<port> (Tailscale name unavailable)` — loopback **with a parenthetical**, not the helper’s clean URL.

MacPorts ships `COLLIE_SKIP_SERVE=1`. That flag changes the **status** `proxy` row (`statusView` L579–584) but **not** `cmdUrl`. `collie url` with skip-serve and no `COLLIE_PUBLIC_URL` still probes Tailscale, then prints the annotated loopback.

---

### 5. `qr`: refuse loopback / require `COLLIE_PUBLIC_URL` — **KEPT**

Helper `cmd_qr` (174–181): if `COLLIE_PUBLIC_URL` empty, error “set COLLIE_PUBLIC_URL to your reverse-proxy URL”; else `scripts/qr.ts` with that URL. Never encodes loopback.

1.x `cli/qr.ts` `urlToEncode` (L35–59):

1. `configuredPublicUrl` → encode that, skip tailnet probes.
2. Else if `COLLIE_SKIP_SERVE=1` → refuse (same message family as the helper).
3. Else `bridgeUrl(...)`; if it contains `(Tailscale name unavailable)` → refuse (“encoding `bridgeUrl`'s loopback placeholder would send a phone to its OWN localhost”).
4. Warn if tailnet ACL is deny-all, but still draw.

MacPorts default `COLLIE_SKIP_SERVE=1` keeps the helper’s “must set `COLLIE_PUBLIC_URL`” rule. Without skip-serve, 1.x will QR the tailnet URL — extra, not a loss.

Renderer still lives in `scripts/qr.ts` (`renderQr`); 1.x imports it.

---

### 6. `push-keys` writing VAPID into a caller-chosen file — **LOST**

Helper `cmd_push_keys` (126–133):

- Requires `--env-file PATH` (exit 2 otherwise).
- `mkdir -p "$(dirname "$env_file")"` then `scripts/push-keys.ts "$env_file" "$@"`.
- Upstream 0.36.1 `scripts/push-keys.ts` CLI: `push-keys.ts <path/to/.env> [mailto:…] [--force]` (`import.meta.main`, argv `envPath`).

README example: `collie --env-file ~/.config/collie.env push-keys mailto:you@example.com`.

1.x `cmdPushKeys` (`cli/push-keys.ts` L188–191):

```
const envPath = join(deps.ctx.configDir, ".env");
```

Comment L250–252: “the verb takes no path (the config dir is `CliContext`'s, resolved once…)”.

Generating keys, `--force`, subject update, symlink refusal, mode 600: **KEPT**. Arbitrary destination file: **LOST**. Workaround without a wrapper: put/symlink `.env` under the resolved config dir, or set `HERDR_PLUGIN_CONFIG_DIR` to that directory.

---

### 7. `push-test` — **KEPT**

Helper: `source_env` then `scripts/push-test.ts` with optional title/body.

1.x: hyphenated `push-test` and `push test` (`program.ts` L331–343, L466–469) both call `cmdPushTest` (`cli/push.ts` L136–170). Defaults match 0.36.1: `"Collie test 🐕"`, `"Push works — tap to open Collie"`, paneId `"test"`. Same VAPID / empty-store refusals. Extra: prunes dead endpoints and reports the count.

---

### 8. Version from `web/dist/build-info.json` — **KEPT**

Helper `collie_version` (100–115): sed `version` and `sha` from `${share}/web/dist/build-info.json` → `version+sha` or `version` or `unknown`. `source_env` is a no-op for this unless the env file relocates something (it does not; path is hardcoded to share).

1.x `collie version` (`program.ts` L322–329): `collieVersion(ctx.root)` from `bridge/version.ts`.

`versionFiles` (L105–107): `[root/web/dist/build-info.json, root/herdr-plugin.toml]`.

`readBuildInfo` (L75–92): JSON `version` + optional `sha` → `version+sha`. Same stamp as the helper. If the bundle is missing, falls back to `herdr-plugin.toml` `version = "…"` with a `(manifest; web not built)` suffix (`collieVersionFrom` L54–57). Helper had no manifest fallback.

`root` is `pluginRoot()` (`COLLIE_PLUGIN_ROOT`, else checkout next to the binary). MacPorts must install `web/dist/build-info.json` next to that root (or inject `COLLIE_PLUGIN_ROOT`).

---

### 9. `NODE_PATH` / `bun --no-install` runtime — **REPLACED**

Helper `setup_node_path` + `run_bun` (63–82):

- `NODE_PATH=${prefix}/share/${name}/node_modules`.
- `exec bun run --no-install` so a daemon never downloads packages.
- Portfile copies `node_modules`, `bridge/`, `web/dist`, `scripts/*.ts`.

1.x:

- Supervised argv is `<root>/bin/collie _exec-bridge` (`unit.ts` `collieBinary` / `bridgeCommand`).
- Compiled binary; `bridge/root.ts` cannot use `import.meta.dir` under `bun build --compile` (embedded `/$bunfs`). `COLLIE_PLUGIN_ROOT` is baked into the plist for that reason (`unit.ts` L106–109).
- No `NODE_PATH`, no `bun run --no-install`. Optional `web-push` is still a dynamic `import("web-push")` from `push-keys` after keys are written (`push-keys.ts` L295–300).

Packaging implication (not a helper function): 1.x needs a compiled `bin/collie` plus a checkout root containing `web/dist` (and `herdr-plugin.toml` as the root marker). It does not need the bash helper’s bun-on-TypeScript launch path.

---

### Code Patterns

Helper dispatch is a bash `case` on the first non-option arg; env is sourced in-process then `exec` bun.

1.x dispatch is commander over `COMMANDS`; env is parsed (not sourced) once in `loadContext` and passed as `CliContext.env`. No verb reads `process.env` on its own (`cli/context.ts` L12–16).

### Related Specs

- `.trellis/tasks/09-02-collie-1.2.0/prd.md` — still TBD.
- Archived helper design: `.trellis/tasks/archive/2026-08/08-23-collie-helper-ctl-gap/` (why `--env-file` and `bridge` exist).

## Caveats / Not Found

- Did not run the 1.2.0 binary; classifications are from tagged v1.1.0 sources.
- `collie start` on Darwin writes `~/Library/LaunchAgents/herdr.collie.plist`, not MacPorts’ `org.macports.collie`. Dropping the helper does not automatically preserve the MacPorts daemon identity.
- 1.x `status` `service` row looks at `herdr.collie` in the user `gui/<uid>` domain. A system LaunchDaemon `org.macports.collie` is invisible to that row.
- Helper `bridge` forwarded extra args to `bridge/index.ts`. `_exec-bridge` ignores argv except the `--instance` marker used only by `isOurBridge` (`unit.ts` L91–96).
- Did not inventory 1.x-only verbs (`start`/`stop`/`pack`/`pair`/…). Out of scope.
