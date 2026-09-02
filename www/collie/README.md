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
```

```sh
sudo port load collie
sudo port unload collie
```

Do not run `collie start` (it writes `herdr.collie` and fights this job).
Do not run `collie update`; use MacPorts.

| Variable | Where | Value |
| --- | --- | --- |
| `COLLIE_PLUGIN_ROOT` | plist (required) | `${prefix}/share/collie` |
| `HERDR_PLUGIN_CONFIG_DIR` | plist (required) | `${prefix}/etc/collie` → `.env` |
| `COLLIE_STATE_DIR` | plist (system job) | `${prefix}/var/lib/collie` |
| Everything else | `.env` | bind, skip-serve, socket, VAPID, hosts, … |

`pluginRoot()` and config-dir discovery run **before** `.env` is opened, so
the first two cannot live only in the file. A login-user LaunchAgent can omit
`COLLIE_STATE_DIR` (default `~/.local/state/collie`).

`${prefix}/share/collie/local.macports.collie.plist` is a disabled user-agent
reference with prefix paths filled in. It is not loaded into
`~/Library/LaunchAgents`. The live system job is
`${prefix}/etc/LaunchDaemons/org.macports.collie/org.macports.collie.plist`.
