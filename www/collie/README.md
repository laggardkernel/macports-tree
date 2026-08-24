# collie

MacPorts packaging for
[AltanS/collie](https://github.com/AltanS/collie). Vite builds `web/dist`,
and Bun serves that tree plus `/api`.

`files/local.macports.collie.plist` is a **user LaunchAgent template**. The
Portfile does not install it into `~/Library/LaunchAgents`.

## Herdr plugin vs MacPorts paths

The PWA and `package.json` must remain siblings of `bridge/`. Collie resolves
them from `import.meta.dir`, not from the process working directory.

```text
<PLUGIN_ROOT>/
  package.json
  node_modules/          # after bun install; web-push lives here
  bridge/index.ts
  web/dist/
```

<!-- markdownlint-disable MD013 -->

| Path or behavior | Herdr plugin (`herdr plugin install` / `link`) | This Portfile (system LaunchDaemon) |
| --- | --- | --- |
| Checkout / app files | `~/.config/herdr/plugins/github/<hashed-id>/`, or the linked clone | `${prefix}/share/collie/` |
| Built UI | `<PLUGIN_ROOT>/web/dist` | `${prefix}/share/collie/web/dist` |
| Bridge entry | `<PLUGIN_ROOT>/bridge/index.ts` | `${prefix}/share/collie/bridge/index.ts` |
| Config / `.env` | `~/.config/herdr/plugins/config/herdr.collie/.env`, sourced by `collie-ctl.sh` | Optional `--env-file PATH` on `${prefix}/bin/collie`; otherwise plist/process env |
| `web-push` | `<PLUGIN_ROOT>/node_modules/web-push` after `bun install` at the checkout root | `${prefix}/share/collie/node_modules/web-push` |
| Push helpers | `scripts/push-keys.ts`, `scripts/push-test.ts` via `collie-ctl.sh` | `${prefix}/bin/collie push-keys` / `push-test` |
| Diagnostics | `collie-ctl.sh status` / `url` / `version` / `qr` | `${prefix}/bin/collie status` / `url` / `version` / `qr` |
| Herdr socket | `~/.config/herdr/herdr.sock` | Daemon account's `~/.config/herdr/herdr.sock` unless `HERDR_SOCKET_PATH` is set |
| Runtime state | `~/.local/state/collie/` | `${prefix}/var/lib/collie`, set through `COLLIE_STATE_DIR` |
| Supervisor | User LaunchAgent `herdr.collie` | System LaunchDaemon `org.macports.collie` |
| Process working directory | `<PLUGIN_ROOT>` | `${prefix}/var/lib/collie` |
| Logs | `<config-dir>/collie.log` | None unless plist log keys are added |
| Transcript defaults | Login user's agent homes | Daemon account's agent homes unless transcript roots are set |

<!-- markdownlint-enable MD013 -->

Runtime state includes the audit trail, uploads, push subscriptions, snooze,
notification preferences, activity, and update state.

The system daemon normally needs an explicit `HERDR_SOCKET_PATH` to reach a
login user's Herdr socket. It also needs explicit transcript roots to read
that user's agent homes.

## User LaunchAgent template

`files/local.macports.collie.plist` runs `/opt/local/bin/collie bridge` as the
login user. It declares the default bind host and port so they are easy to
find, but leaves home-derived paths unset. Collie resolves those paths with
`homedir()` under the login user, so they match the Herdr plugin even when
launchd does not provide a `HOME` variable.

<!-- markdownlint-disable MD013 -->

| Path or setting | Value |
| --- | --- |
| Bind host | `COLLIE_HOST=127.0.0.1` |
| Bind port | `COLLIE_PORT=8787` |
| Managed front door | `COLLIE_SKIP_SERVE=1`; none is configured by this package |
| Herdr socket | `~/.config/herdr/herdr.sock` (bridge fallback) |
| Runtime state | `~/.local/state/collie` (bridge fallback) |
| Transcripts | Login user's agent homes (bridge fallbacks) |

<!-- markdownlint-enable MD013 -->

The template is disabled and is not installed into `~/Library/LaunchAgents`.
launchd does not expand `$HOME` or `~` in plist path strings; use absolute
paths when adding path values.

The system LaunchDaemon declares the same `COLLIE_HOST`, `COLLIE_PORT`, and
`COLLIE_SKIP_SERVE` values. It additionally sets `COLLIE_STATE_DIR=${prefix}/var/lib/collie`,
because its account's home is not an appropriate MacPorts state directory.
No other bridge default has a universally correct replacement:

- `HERDR_SOCKET_PATH` depends on which user's Herdr instance should be served.
- Transcript roots depend on which agent tools and user homes should be read.
- Security and Web Push values depend on the deployment and credentials.

Keep `COLLIE_HOST=127.0.0.1` unless the security consequences are understood.
Collie works directly at `http://127.0.0.1:8787`. External access is optional
and is not configured by this package. From 0.35.0, Host validation fails
closed: a reverse proxy or tunnel must set `COLLIE_PUBLIC_HOSTS` to the public
hostname (and usually `COLLIE_ALLOWED_ORIGINS` / `COLLIE_PUBLIC_URL`).
Loopback Hosts still pass without that list. `COLLIE_ALLOW_ANY_HOST=1` opts
out. Change `COLLIE_PORT` when port `8787` conflicts with another service.

## Environment variables

The MacPorts `collie` helper is a subcommand dispatcher. Global options come
before the verb. Bare `collie` prints usage and exits 2.

```sh
collie [--env-file PATH] bridge [args...]  # bun run --no-install …/bridge/index.ts
collie [--env-file PATH] status            # loopback probe + local/proxy URLs
collie [--env-file PATH] url               # COLLIE_PUBLIC_URL, else loopback
collie [--env-file PATH] version           # web/dist/build-info.json stamp
collie [--env-file PATH] qr                # terminal QR of COLLIE_PUBLIC_URL
collie --env-file PATH push-keys […]       # scripts/push-keys.ts
collie [--env-file PATH] push-test […]     # scripts/push-test.ts
```

`--env-file` is optional except for `push-keys`. When it is passed, the helper
sources that file (`set -a; . PATH`) before exec. When it is omitted, nothing
is sourced — set variables on the process or in the launchd plist.
`push-keys` always needs `--env-file`; that is the file it writes.
`qr` always needs `COLLIE_PUBLIC_URL` (loopback is not a phone URL).

`--no-install` prevents a daemon from downloading missing packages at runtime.
`NODE_PATH` is set to `${prefix}/share/collie/node_modules` so `web-push` and
`qrcode-terminal` are found even if the working directory is not the app root.

A plugin install does not set `NODE_PATH`. `collie-ctl.sh build` / the
manifest `[[build]]` step runs `bun install` in `<PLUGIN_ROOT>`, which is
the directory that contains `package.json`. Bun then resolves `import "web-push"`
from `bridge/index.ts` by walking up to that `package.json` and using
`<PLUGIN_ROOT>/node_modules`. This port copies the same layout under
`${prefix}/share/collie/`.

### Web Push

Off until VAPID keys are in the environment the bridge actually sees.

`herdr plugin action invoke push-keys --plugin herdr.collie` is not a Herdr
builtin. The plugin manifest runs `bash scripts/collie-ctl.sh push-keys`,
which execs `scripts/push-keys.ts` against the plugin config dir's `.env`.
The script generates a P-256 VAPID pair with `node:crypto` (it does not
need `web-push` for keygen) and writes `COLLIE_VAPID_PUBLIC` /
`COLLIE_VAPID_PRIVATE` / optional `COLLIE_VAPID_SUBJECT` at mode 600.

This port ships that same script:

```sh
collie --env-file ~/.config/collie.env push-keys mailto:you@example.com
```

Put `--env-file`, the absolute path, and `bridge` in `ProgramArguments` —
global options before the verb — then reload the job so the bridge reads the
keys. `kickstart -k` does not pick up a changed plist; bootout + bootstrap
does.

```sh
collie --env-file ~/.config/collie.env push-test
```

Official `collie-ctl.sh` sources `<config-dir>/.env` before starting the
same Bun process. A plugin `.env` can therefore contain any bridge variable.
“Bridge + ctl” below means the control script also reads the value for its
own behavior.

### Bun bridge

<!-- markdownlint-disable MD013 -->

| Variable | Read by | Default | Role |
| --- | --- | --- | --- |
| `HERDR_SOCKET_PATH` | Bridge + ctl | `~/.config/herdr/herdr.sock` | Herdr control socket |
| `HERDR_PLUGIN_STATE_DIR` | Bridge | See next row | Highest-priority runtime state directory |
| `COLLIE_STATE_DIR` | Bridge | `~/.local/state/collie` | Runtime state when `HERDR_PLUGIN_STATE_DIR` is unset |
| `COLLIE_HOST` | Bridge | `127.0.0.1` | Bind address |
| `COLLIE_PORT` | Bridge + helper | `8787` | Bridge bind port; helper `status` / `url` use it for the loopback URL |
| `COLLIE_HERDR_DIAL` | Bridge | `auto` | Socket dialer: `auto`, `net`, or `bun` |
| `COLLIE_POLL_MS` | Bridge | `1500` | Fast poll interval in milliseconds |
| `COLLIE_POLL_IDLE_MS` | Bridge | `12000` | Safety-net poll while the event stream is healthy |
| `COLLIE_NOTIFY_DELAY_MS` | Bridge | `30000` | Push debounce in milliseconds |
| `COLLIE_READ_LINES` | Bridge | `200` | Pane scrollback lines |
| `COLLIE_SUBMIT_KEYS` | Bridge | `Enter` | Comma-separated keys sent after a reply |
| `COLLIE_MULTI_SESSION` | Bridge | On | Discover every Herdr session under the config root |
| `COLLIE_TRANSCRIPT` | Bridge | On | Read pane history from agent session logs |
| `COLLIE_TRANSCRIPT_ROOT` | Bridge | `~/.claude/projects` | Comma-separated Claude journal roots |
| `COLLIE_CODEX_ROOT` | Bridge | `$CODEX_HOME/sessions` or `~/.codex/sessions` | Codex journals |
| `COLLIE_PI_ROOT` | Bridge | `$PI_CODING_AGENT_DIR/sessions` or `~/.pi/agent/sessions` | Pi journals |
| `COLLIE_OPENCODE_ROOT` | Bridge | `$XDG_DATA_HOME/opencode` or `~/.local/share/opencode` | OpenCode journals |
| `COLLIE_TRUSTED_USER` | Bridge | Empty | A present `Tailscale-User-Login` header must match this value |
| `COLLIE_DEVICE_HEADER` | Bridge | Empty | Name of the proxy-injected device-id header |
| `COLLIE_DEVICE_ALLOWLIST` | Bridge | Empty | Comma-separated device ids allowed to write |
| `COLLIE_ALLOWED_ORIGINS` | Bridge | Empty | Comma-separated full browser origins |
| `COLLIE_PUBLIC_HOSTS` | Bridge | Empty | Comma-separated Host-header allowlist |
| `COLLIE_VAPID_PUBLIC` | Bridge | Empty | Web Push public key |
| `COLLIE_VAPID_PRIVATE` | Bridge | Empty | Web Push private key |
| `COLLIE_VAPID_SUBJECT` | Bridge | `mailto:admin@example.com` | Web Push subject |
| `COLLIE_SKIP_SERVE` | Bridge + ctl | Off | Disable the control script's managed front door and select the corresponding bridge warnings |
| `COLLIE_PUBLIC_URL` | Helper | Empty | Reverse-proxy URL printed by `status` / `url` and encoded by `qr` |
| `COLLIE_UPDATE_REPO` | Bridge | `AltanS/collie` | GitHub repository used for update checks |

<!-- markdownlint-enable MD013 -->

The bridge also uses `HOME` through `homedir()`, plus `CODEX_HOME`,
`PI_CODING_AGENT_DIR`, and `XDG_DATA_HOME` when deriving defaults. On Windows,
it also uses `APPDATA`.

### `collie-ctl.sh` only

These are not read by `bun run bridge/index.ts`. They are unused by the
MacPorts helper and user LaunchAgent template. `--env-file` is this port's
stand-in for sourcing `<config-dir>/.env`.

<!-- markdownlint-disable MD013 -->

| Variable | Role |
| --- | --- |
| `HERDR_PLUGIN_CONFIG_DIR` | Directory containing the `.env` sourced by the control script |
| `COLLIE_SERVE_MODE` | `https` or `http` mode for managed `tailscale serve` |
| `BUN_INSTALL` | Alternative Bun installation root used while locating `bun` |
| `SKIP_VERSION_CHECK` | Skip release-version consistency checks during `collie-ctl.sh build` |
| `SKIP_TYPECHECK` | Skip TypeScript checks during `collie-ctl.sh build` |

<!-- markdownlint-enable MD013 -->

The script creates private `COLLIE_SERVE_*` variables for inline ownership
checks. They are implementation details, not user configuration.

### Vite development server only

| Variable | Role |
| --- | --- |
| `COLLIE_DEV_TARGET` | API proxy target for `vite dev` |
| `COLLIE_DEV_HOSTS` | Additional Host headers accepted by `vite dev` |
