# collie

MacPorts packaging for [AltanS/collie](https://github.com/AltanS/collie).

Vite builds `web/dist`; `bun build --compile` produces `bin/collie`. The
job runs `_exec-bridge`.

```text
${prefix}/share/collie/
  bin/collie
  web/dist/
  herdr-plugin.toml
  package.json
  org.macports.collie.plist      # paths filled in
  local.macports.collie.plist    # disabled user-agent reference
${prefix}/bin/collie → share/collie/bin/collie
${prefix}/etc/collie/
  .env.example
  cache-rules.toml.example
  commands.toml.example
  keys.toml.example
  launchers.toml.example
  quick-replies.toml.example
  spaces.toml.example
  theme.toml.example
```

```sh
sudo port load collie
sudo port unload collie
```

Do not run `collie start` (it writes `herdr.collie` and fights this job).
Do not run `collie update`, and do not use the phone Updates page
(Settings → Updates / the top-of-app band). This install is a MacPorts
tree, not a `versions/` + `current` layout, so self-update refuses.
Upgrade with `sudo port upgrade collie`.

Optional operator overlays live next to `.env`: `commands.toml`,
`keys.toml`, `launchers.toml`, `quick-replies.toml`, `spaces.toml`,
`theme.toml`, `cache-rules.toml`.
Examples are packaged in `${prefix}/etc/collie/`; copy a file to the
live name only if you want that overlay. Missing files keep the shipped
catalogs. `launchers.toml` is the `POST /api/launch` allowlist;
`cache-rules.toml` overrides prompt-cache TTLs.

| Variable | Where | Value |
| --- | --- | --- |
| `PATH` | plist | `${prefix}/bin:/usr/bin:/bin:/usr/sbin:/sbin` |
| `COLLIE_PLUGIN_ROOT` | plist (required) | `${prefix}/share/collie` |
| `HERDR_PLUGIN_CONFIG_DIR` | plist (required) | `${prefix}/etc/collie` → `.env` |
| `COLLIE_STATE_DIR` | plist (system job) | `${prefix}/var/lib/collie` |
| Everything else | `.env` | bind, skip-serve, socket, VAPID, hosts, … |

`pluginRoot()` and config-dir discovery run **before** `.env` is opened, so
the first two cannot live only in the file. A login-user LaunchAgent can omit
`COLLIE_STATE_DIR` (default `~/.local/state/collie`).

`${prefix}/share/collie/local.macports.collie.plist` is a disabled user-agent
reference with prefix paths filled in. Copy it to `~/Library/LaunchAgents`
and load it yourself to run as the current user instead of root. The live
system job is
`${prefix}/etc/LaunchDaemons/org.macports.collie/org.macports.collie.plist`.
