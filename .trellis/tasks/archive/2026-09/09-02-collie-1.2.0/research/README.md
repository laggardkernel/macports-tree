# Research index — collie 0.36.1 helper → 1.2.0 CLI

Date: 2026-09-02

| File | Summary |
|---|---|
| [helper-vs-1.x-cli.md](./helper-vs-1.x-cli.md) | Helper capabilities vs upstream 1.2.0 `bin/collie`: **LOST** arbitrary `--env-file` and caller-chosen `push-keys` path; **REPLACED** foreground `bridge` (`_exec-bridge`) and bun/`NODE_PATH` runtime; **KEPT** status TCP probe, `COLLIE_PUBLIC_URL`, qr loopback refusal, `push-test`, build-info version. |
| [exec-bridge-env.md](./exec-bridge-env.md) | `_exec-bridge` reads only `<configDir>/.env`. Dir order: `HERDR_PLUGIN_CONFIG_DIR` → named `COLLIE_INSTANCE` conventional dir → herdr → `~/.config/herdr/plugins/config/herdr.collie` → `~/.config/collie`. Parsed by `loadContext`, not by the bridge. No `--env-file`. Launchd plist is path vars only. |
