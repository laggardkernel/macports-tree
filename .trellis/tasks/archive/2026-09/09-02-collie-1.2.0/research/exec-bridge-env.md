# Research: where `_exec-bridge` reads `.env`

- Query: exact `.env` path(s), overrides, whether `_exec-bridge` parses `.env` itself, `--env-file` equivalent, launchd vs in-process secrets
- Scope: mixed (upstream 1.x CLI + bridge, sources read at v1.1.0; local MacPorts plists for contrast). Shipping tag is v1.2.0.
- Date: 2026-09-02

Upstream tag: `v1.1.0` (`cli/context.ts`, `cli/lifecycle.ts`, `cli/unit.ts`, `bridge/config.ts`, `cli/deps.ts`, `cli/program.ts`).

## Findings

### Files Found

| File Path | Description |
|---|---|
| https://github.com/AltanS/collie/blob/v1.1.0/cli/context.ts | `resolveConfigDir`, `parseEnvFile`, `loadContext` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/lifecycle.ts | `cmdExecBridge` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/deps.ts | `lifecycleDeps` → `loadContext` |
| https://github.com/AltanS/collie/blob/v1.1.0/cli/unit.ts | `bridgeEnvironment`, `launchAgentPlist`, `systemdUnit` |
| https://github.com/AltanS/collie/blob/v1.1.0/bridge/config.ts | `loadConfig` reads `process.env` only; `resolveConfigDir` for toml paths |
| `www/collie/files/org.macports.collie.plist` | Current MacPorts daemon env (path/bind vars, no `.env`) |

### Call chain

```
collie _exec-bridge
  cli/program.ts COMMANDS → lifecycleCommand(..., cmdExecBridge)
  cli/deps.ts lifecycleDeps(io)
    loadContext()                    ← parses <configDir>/.env HERE
  cli/lifecycle.ts cmdExecBridge(deps)
    copies ctx.env + bridgeEnvironment onto process.env
    await import("../bridge/index.ts")
  bridge/config.ts loadConfig()      ← process.env only; does not open .env
```

---

### 1. Exact file path(s) tried, in order

There is **one** file actually opened: `join(configDir, ".env")`.

`loadContext` (`cli/context.ts` L477–498):

1. `root = pluginRoot()` (checkout; not used for `.env`).
2. `home = resolveHome(process.env)` — `$HOME` if set, else `os.homedir()`, else `"/"`.
3. `configDir = resolveConfigDir({ env: process.env, home, fileExists, askHerdr })`.
4. `envPath = join(configDir, ".env")`.
5. `readIfPresent(envPath)` — missing/unreadable → skip; no other filenames.

`resolveConfigDir.pick()` (`cli/context.ts` L228–269), using **process env only** (before any `.env` merge):

Let `PLUGIN_ID = "herdr.collie"`.

| Step | Condition | Path chosen |
|---|---|---|
| 1 | `HERDR_PLUGIN_CONFIG_DIR` trim-nonempty | **that directory, immediately.** No `.env` existence check. |
| 2 | `COLLIE_INSTANCE` matches `^[a-z0-9-]{1,16}$` | `$HOME/.config/herdr/plugins/config/herdr.collie-<instance>/` **only if that dir contains `.env`**. Else **throw** — no fallback. Does **not** call `herdr`. |
| 3 | `herdr plugin config-dir herdr.collie` stdout nonempty **and** that dir has `.env` | Herdr’s answer. |
| 4 | `$HOME/.config/herdr/plugins/config/herdr.collie/.env` exists | Conventional unsuffixed Herdr plugin config dir. |
| 5 | `$HOME/.config/collie/.env` exists | Legacy. |
| 6 | nothing has a `.env` | Herdr’s answer if nonempty, else `$HOME/.config/collie`. |

Then the file is always `<that-dir>/.env`.

If step 1–5 picked a dir other than legacy and a legacy `.env` also exists, stderr gets: `note: ignoring legacy ~/.config/collie/.env — config now lives in <dir>/.env` (suppressed when `COLLIE_INSTANCE` is set).

`COLLIE_INSTANCE` used for **discovery** is the process-env value, shape-checked only. `resolveInstance` (after merge) is a separate step and **throws** if the merged env has a named instance without a numeric `COLLIE_PORT`.

There is no search for `collie.env`, `*.env`, or an argv path.

---

### 2. Env vars that override that path

| Variable | When read | Effect |
|---|---|---|
| `HERDR_PLUGIN_CONFIG_DIR` | process env, first | Absolute win: that directory is `configDir`. File is still `.env` inside it. |
| `COLLIE_INSTANCE` | process env, for discovery | If usable, skip Herdr/legacy; require `~/.config/herdr/plugins/config/herdr.collie-<name>/.env` or throw. After merge, also names units/pidfiles. |
| `HOME` | `resolveHome` | Relocates every `~`-based candidate. |
| `COLLIE_PLUGIN_ROOT` | `pluginRoot()`, not config dir | Checkout root (`web/dist`, binary layout). Does not move `.env`. |

Not overrides:

- `COLLIE_STATE_DIR` / `HERDR_PLUGIN_STATE_DIR` — runtime state (`resolveStateDir` in `bridge/config.ts` L382–387), not config.
- `COLLIE_PORT` — listener port; required alongside a named instance after merge, does not change config dir.
- Asking Herdr (`herdr plugin config-dir herdr.collie`) is a **binary on PATH**, not an env var. Gated on `.env` existing in the answered dir.

A `.env` **inside** the file cannot redirect which file is read: `resolveConfigDir` runs on process env before the merge (`loadContext` L480–485, comment L224–226). Putting `HERDR_PLUGIN_CONFIG_DIR` only in `.env` is too late for discovery (it would still apply to later `deriveSettings` / `resolveInstance` via the merge).

Bridge-side `bridge/config.ts` `resolveConfigDir` (L449–454) is a **second, simpler** function used for `commands.toml` / `keys.toml` / etc.:

```
env.HERDR_PLUGIN_CONFIG_DIR ?? join(home, ".config", "collie")
```

No Herdr spawn, no instance suffix, no `.env` existence test. It does not parse `.env`. After `_exec-bridge` copies `bridgeEnvironment` (which always sets `HERDR_PLUGIN_CONFIG_DIR`), this agrees with the CLI dir.

---

### 3. Does `_exec-bridge` itself parse `.env`, or only inherit launchd env?

**The CLI parses `.env` in `loadContext` before `cmdExecBridge` runs. The bridge process does not open `.env`.**

`cmdExecBridge` (`cli/lifecycle.ts` L483–499):

```
const spec = serviceSpec(deps.ctx, resolveTailscaleHosts(deps));
const env = { ...stringEnv(deps.ctx.env), ...bridgeEnvironment(spec) };
for (const [k, v] of Object.entries(env)) process.env[k] = v;
await import("../bridge/index.ts");
```

`deps.ctx.env` is already `.env`-merged (`lifecycleDeps` → `loadContext`). Comment on `cmdExecBridge` (L489–490): “The plist carries paths only, so the merged `.env` is applied here — this is where a `COLLIE_VAPID_PRIVATE` in the mode-600 file reaches the bridge.”

`.env` parsing details (`parseEnvFile` L122–148): assignment-only (not `source`d). `export` prefix, `#` comments, quoted values. `tightenEnvFile` warns and tries chmod 0600.

Then `bridge/config.ts` `loadConfig()` (L456–513) reads **`process.env` only** (`envInt`/`envBool`/`envList`/`process.env.COLLIE_*`). No `readFile` of `.env`. VAPID comes from `process.env.COLLIE_VAPID_*` (L507–509).

systemd extra: generated unit also has `EnvironmentFile=-${configDir}/.env` (`unit.ts` L168–169). Leading `-` means missing file is not a failure. So on systemd, `.env` is injected **twice**: by systemd into the process env, then parsed again by `loadContext` (`.env` still wins; `shadowNotes` may warn if values differ).

launchd has **no** `EnvironmentFile` analogue.

If `_exec-bridge` is started with **only** launchd path vars and **no** `<configDir>/.env` file, `loadContext` merges nothing; the bridge sees plist env + ambient process env.

---

### 4. Is there a `--env-file` equivalent in 1.x?

**No.**

`cli/program.ts` `buildProgram` / `helpText` / `normalizeArgv`: documented extras are `--plain` and `--version`/`-V`. No `--env-file`. Verbs do not parse one.

Functional stand-in:

```
HERDR_PLUGIN_CONFIG_DIR=/chosen/dir collie _exec-bridge
```

reads `/chosen/dir/.env` if that file exists. The **filename** is not choosable. `~/.config/collie.env` (MacPorts README) is not a 1.x path.

---

### 5. Does the launchd plist bake secrets, or only path vars, with `.env` loaded in-process?

**Path vars only. Secrets stay in mode-600 `.env`, loaded in-process.**

`bridgeEnvironment` (`cli/unit.ts` L100–126), quoted comment:

> The environment the bridge is launched with. PATHS ONLY, never config values: the plist has to be world-readable (launchd refuses a world-writable one) while `.env` is mode 600 and may hold `COLLIE_VAPID_PRIVATE` — so `_exec-bridge` parses `.env` itself at launch rather than anything baking a Web Push signing key into a readable file.

Baked keys:

| Key | Source |
|---|---|
| `HERDR_SOCKET_PATH` | `spec.socket` |
| `COLLIE_PORT` | `spec.port` |
| `HERDR_PLUGIN_CONFIG_DIR` | `spec.configDir` — so login-time `_exec-bridge` does not spawn `herdr` |
| `COLLIE_PLUGIN_ROOT` | `spec.root` — compiled binary cannot derive checkout from module path |
| `COLLIE_INSTANCE` | only if named instance |
| `COLLIE_TAILSCALE_HOSTS` | only if discovery produced a nonempty allowlist |

`launchAgentPlist` (`unit.ts` L188–227): those keys under `EnvironmentVariables`. Mode `0644` (`AGENT_FILE_MODE`). No VAPID, no `COLLIE_PUBLIC_URL`, no mux secrets. Stdout/stderr → `<configDir>/collie.log`. `ProgramArguments` = `<root>/bin/collie`, `_exec-bridge`, optional `--instance <name>`.

`--instance` is **not** read by `_exec-bridge`; it exists so `isOurBridge` can tell two binaries apart (`unit.ts` L91–96). Instance identity travels in `COLLIE_INSTANCE`.

systemd additionally lists the same `Environment=` keys **plus** `EnvironmentFile=-<configDir>/.env`.

---

### Contrast: current MacPorts plists (not 1.x)

`www/collie/files/org.macports.collie.plist` bakes:

- `COLLIE_HOST=127.0.0.1`
- `COLLIE_PORT=8787`
- `COLLIE_SKIP_SERVE=1`
- `COLLIE_STATE_DIR=@@PREFIX@@/var/lib/@@NAME@@`

`ProgramArguments`: `@@PREFIX@@/bin/@@NAME@@`, `bridge`. **No** `HERDR_PLUGIN_CONFIG_DIR`, **no** `.env` load unless the operator adds `--env-file` to argv. No VAPID in the plist today either.

`local.macports.collie.plist` bakes host/port/skip-serve only.

So: MacPorts currently puts **bind/skip-serve/state** in the plist and treats `--env-file` as the optional secrets path. 1.x puts **path pointers** in the plist and always tries `<configDir>/.env` in-process.

### Code Patterns

- One `.env` reader for all verbs: `loadContext` / `parseEnvFile`. Bridge never re-parses.
- Config dir discovery is process-env-only so Herdr vs CLI cannot pick different files (comment at `CliContext` L12–16).
- `.env` overrides ambient env (`Object.assign(env, fromFile)` L497), matching `set -a; . .env`.
- `HERDR_PLUGIN_CONFIG_DIR` is the launchd/systemd injection that pins that discovery without spawning `herdr` at login (`unit.ts` L106–107).

### External References

- [v1.1.0 cli/context.ts](https://raw.githubusercontent.com/AltanS/collie/v1.1.0/cli/context.ts)
- [v1.1.0 cli/lifecycle.ts](https://raw.githubusercontent.com/AltanS/collie/v1.1.0/cli/lifecycle.ts)
- [v1.1.0 cli/unit.ts](https://raw.githubusercontent.com/AltanS/collie/v1.1.0/cli/unit.ts)
- [v1.1.0 bridge/config.ts](https://raw.githubusercontent.com/AltanS/collie/v1.1.0/bridge/config.ts)
- [docs/deployment.md multiple instances](https://github.com/AltanS/collie/blob/main/docs/deployment.md) — documents `HERDR_PLUGIN_CONFIG_DIR` and `EnvironmentFile=-<config dir>/.env` on systemd.

## Caveats / Not Found

- `bridge/index.ts` was not fully read; `loadConfig()` is the documented env reader for the bridge and does not parse `.env`.
- `instanceSuffixOf` lives in `bridge/front-door.ts` (not fetched). Comments and `unit.ts` show unsuffixed `herdr.collie` vs `herdr.collie-v1`.
- Did not execute `collie _exec-bridge` to confirm merge order empirically; the code path above is complete in the tagged sources.
