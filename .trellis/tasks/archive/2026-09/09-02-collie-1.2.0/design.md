# Design: collie 1.2.0 packaging

## Boundaries

In: `www/collie/Portfile`, `www/collie/files/org.macports.collie.plist`, `www/collie/files/local.macports.collie.plist`, `www/collie/README.md`. Delete `www/collie/files/collie`.

Out: upstream source patches unless a compile/layout bug forces one. No change to other ports.

## Layout

Plugin root (checkout analogue): `${prefix}/share/collie/`

```text
${prefix}/share/collie/
  bin/collie              # bun --compile of cli/main.ts
  web/dist/               # Vite PWA
  herdr-plugin.toml       # pluginRoot() marker
  package.json            # _exec-bridge readFileSyncs this at boot; not optional
  (optional) node_modules/  # only if the compiled binary still dlopen/import web-push from disk
${prefix}/bin/collie → ${prefix}/share/collie/bin/collie
${prefix}/etc/collie/     # system HERDR_PLUGIN_CONFIG_DIR
  collie.env.example      # immutable example (or share/examples)
  .env                    # created in post-activate if missing; never overwritten
${prefix}/var/lib/collie  # COLLIE_STATE_DIR (system daemon)
${prefix}/var/log/collie  # keepdirs; optional StandardOutPath
```

`pluginRoot()` order: `COLLIE_PLUGIN_ROOT` if absolute, else a source path that contains `herdr-plugin.toml`, else `dirname(dirname(execPath))`. A symlink `${prefix}/bin/collie` → `share/collie/bin/collie` makes the last guess work **if** `process.execPath` is the real binary. Still set `COLLIE_PLUGIN_ROOT` in the plist so launchd does not depend on execPath resolution.

## Build

1. `bun install --frozen-lockfile` in `web/`, then `bun run build`. Fail if `web/dist/index.html` is missing.
2. Root `bun install --frozen-lockfile` (needed to compile; includes commander/ink/react).
3. `bun build --compile --target=bun ./cli/main.ts --outfile bin/collie`. Fail if the binary is not executable.
4. Skip `SKIP_VERSION_CHECK` / full `collie build` typecheck on the operator path if they pull extra RAM/time; the Portfile should compile CLI + Vite directly (same two artifacts `cli/build.ts` swaps). Do not run oxlint (upstream removed it from the operator build for low-RAM hosts).

`depends_build`: `path:bin/bun:bun`. Drop `depends_run bun` if the compiled binary is self-contained; re-add only if implement verification shows the daemon still execs `bun`.

Drop `supported_archs noarch`. Installed output is a host-arch Bun executable.

## Launchd

System (`org.macports.collie`) and user template (`local.macports.collie`) both:

```text
ProgramArguments: @@PREFIX@@/bin/collie  _exec-bridge
WorkingDirectory: @@PREFIX@@/share/collie
Environment:
  COLLIE_HOST=127.0.0.1
  COLLIE_PORT=8787
  COLLIE_SKIP_SERVE=1
  COLLIE_PLUGIN_ROOT=@@PREFIX@@/share/collie
```

System only:

```text
  COLLIE_STATE_DIR=@@PREFIX@@/var/lib/collie
  HERDR_PLUGIN_CONFIG_DIR=@@PREFIX@@/etc/collie
```

User template omits `HERDR_PLUGIN_CONFIG_DIR` and `COLLIE_STATE_DIR` so `_exec-bridge` uses `~/.config/collie/.env` and `~/.local/state/collie` under the login user.

Keep `COLLIE_SKIP_SERVE=1`. This port does not manage `tailscale serve`. `collie start` would write `~/Library/LaunchAgents/herdr.collie.plist` and fight the system job — notes forbid it; we do not patch `cmdStart`.

KeepAlive: match upstream (`SuccessfulExit=false`, `ThrottleInterval=5`) on both plists.

Do not bake VAPID or other secrets into the plist. `_exec-bridge` loads `<configDir>/.env`.

## `.env`

`loadContext` opens only `<HERDR_PLUGIN_CONFIG_DIR>/.env`. System daemon **must** set that dir: the daemon account’s `~/.config/collie` is the wrong place.

Install an example; `post-activate` copies it to `${prefix}/etc/collie/.env` only if absent (same pattern as grok2api). Notes: move `~/.config/collie.env` → that `.env` (or `~/.config/collie/.env` for the user agent).

`push-keys` writes the same `.env`. Operators run it against the injected config dir (process env or the file already in that dir).

## Compatibility

| 0.36.1 | 1.2.0 |
|---|---|
| `collie bridge` | `_exec-bridge` |
| bash helper + bun runtime | compiled `bin/collie` |
| `--env-file FILE` | `<dir>/.env` + `HERDR_PLUGIN_CONFIG_DIR` |
| noarch | arch-specific |
| `collie status` supervisor line | ignore; use `launchctl` / `port load` |

State under `COLLIE_STATE_DIR` is unchanged in role (audit, uploads, push, snooze). Pairing files may appear after `collie pair`; they live in that state dir. Rollback is `port install collie @0.36.1` (or the previous installed version); pairing files can remain.

## Rollback

Revert the Portfile/`files/`/`README.md` commit. Existing `${prefix}/var/lib/collie` and `${prefix}/etc/collie/.env` stay. 1.x pairing JSON is harmless to 0.36 if unused.

## Risks

- Bun compile output is large (~30MB) and host-arch. Universal builds are not attempted.
- `web-push` is an optional dynamic import. If the compiled binary cannot resolve it, Web Push stays off until we stage `node_modules/web-push` or confirm compile bundled it.
- `collie start` remains in the binary and can still bootstrap a competing user agent. Notes only.
