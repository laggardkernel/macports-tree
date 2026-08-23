# Implement: collie helper diagnostics

1. Rewrite `www/collie/files/collie` dispatch: required verb, add `bridge` / `status` / `url` / `version` / `qr`, keep push verbs.
2. Add `bridge` to `files/org.macports.collie.plist` and `files/local.macports.collie.plist`.
3. Portfile: destroot `qr.ts`, require `node_modules/qrcode-terminal`, bump `revision`, update `notes`.
4. README: helper usage, plist `ProgramArguments`, path table, `--env-file` order.

## Validation

- `bash -n www/collie/files/collie`
- `collie` / unknown verb → usage, exit 2
- `collie --help` lists all verbs
- `collie url` / `status` / `version` work without `--env-file` using process env
- `COLLIE_PUBLIC_URL` unset: `url` prints loopback, `qr` exits nonzero
- Plists contain a `bridge` argument after the helper path

## Rollback

Revert the helper, both plists, Portfile destroot, and README. Do not leave launchd pointing at a helper that requires `bridge` while the binary still treats the default as the bridge, or the inverse.
