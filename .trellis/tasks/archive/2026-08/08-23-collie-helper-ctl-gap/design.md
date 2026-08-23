# Design: collie helper diagnostics

## Boundaries

`${prefix}/bin/collie` is a subcommand dispatcher. Global `--env-file PATH` is parsed before the verb. Launchd does not run the helper with no verb.

| Verb | Process |
| --- | --- |
| `bridge` | `exec bun run --no-install ${share}/bridge/index.ts` (was the implicit default) |
| `status` | probe loopback, print version + local + proxy lines, exit |
| `url` | print one URL |
| `version` | print destrooted `web/dist/build-info.json` stamp |
| `qr` | `exec bun run --no-install ${share}/scripts/qr.ts "$COLLIE_PUBLIC_URL"` |
| `push-keys` / `push-test` | unchanged |

Unknown or missing verb: usage, exit 2.

## Variant C URL contract

This package never manages `tailscale serve`. Do not call `tailscale` or copy `bridge_url()`.

- Local URL: `http://127.0.0.1:${COLLIE_PORT:-8787}`
- Public URL: `COLLIE_PUBLIC_URL` when set
- `url`: public if set, else local
- `qr`: public required; refuse loopback (a phone cannot use it)
- `status` `proxy` line: public, or a note to set it

## Status probe

One `/dev/tcp/127.0.0.1/$port` attempt (macOS `/bin/bash` 3.2). Do not poll. Do not inspect launchd labels — user agent vs system daemon vs a foreground `collie bridge` would all lie differently. The probe is the truth.

Version parser matches upstream `collie_version` against `build-info.json` only. No `herdr-plugin.toml` fallback.

## Packaging

- Destroot `scripts/qr.ts` next to the push scripts.
- Root `bun install --production` already pulls `qrcode-terminal` (`dependencies` in collie 0.32.0). Fail the Portfile build if that module is missing, same as `web-push`.
- Both plists: `ProgramArguments` = helper path, then `bridge`. `--env-file` stays a global option before the verb if an operator adds it.

## Compatibility

`collie` with no args no longer starts the bridge. That is intentional. Installed jobs must pass `bridge` or KeepAlive will loop on usage/exit 2.
