# Implement: collie 1.2.0

## Checklist

1. Bump `www/collie/Portfile`: `github.setup … 1.2.0 v`, `revision 0`, drop `supported_archs noarch`, keep `checksum.skip`.
2. Rewrite `build {}`: web `bun install --frozen-lockfile` + `bun run build`; root install; `bun build --compile --target=bun ./cli/main.ts --outfile bin/collie`. Fail if `web/dist/index.html` or `bin/collie` is missing.
3. Rewrite `destroot`: copy `bin/collie`, `web/dist`, `herdr-plugin.toml`, and `package.json` into `${prefix}/share/collie/`; symlink `${prefix}/bin/collie` → `share/collie/bin/collie`; install `.env` example under `${prefix}/etc/collie/` (or `share/examples`); docs `README.md`/`LICENSE`. Do **not** install `files/collie`. Stop copying `scripts/push-keys.ts` etc. as the user-facing tools.
4. Decide `node_modules` after a local compile: if `_exec-bridge` / `push-test` need `web-push` on disk, copy production `node_modules` (or just `web-push`); else omit. Drop `depends_run bun` if the binary is self-contained; keep `depends_build bun`.
5. Update `files/org.macports.collie.plist` and `files/local.macports.collie.plist`: `_exec-bridge`, `COLLIE_PLUGIN_ROOT`, WorkingDirectory = share dir, KeepAlive/ThrottleInterval as design. System plist: `HERDR_PLUGIN_CONFIG_DIR`, `COLLIE_STATE_DIR`.
6. `post-activate`: create `${prefix}/etc/collie/.env` from the example only if missing; keep `var/lib` and `var/log` dirs.
7. Rewrite `notes` and `www/collie/README.md` (paths, `_exec-bridge`, `.env` dir, `port load` vs `collie start`, ignore `collie status` service row, no `--env-file`).
8. Delete `www/collie/files/collie`.
9. `plutil -lint` on both plists (after substituting tokens in a temp copy if needed). `port lint --nitpick www/collie`.

## Validation

```sh
plutil -lint www/collie/files/org.macports.collie.plist
plutil -lint www/collie/files/local.macports.collie.plist
# after destroot / a prefix install:
${prefix}/bin/collie version
${prefix}/bin/collie --help   # no `bridge` verb; `_exec-bridge` may be hidden
```

Do not treat `collie status`’s `service` line as a pass/fail. Service proof is `launchctl` / `port load`.

If a full destroot is not run, say so; AC1/AC2 then stay unverified until install.

## Risky files

- `www/collie/Portfile` destroot (easy to leave bun-era copies in).
- Both plists (`bridge` leftover would KeepAlive-loop on usage/exit 2).
- Deleting `files/collie` without removing Portfile `xinstall` of it.

## Rollback

Revert the collie packaging commit. Do not delete operator `.env` or `var/lib/collie`.

## Before `task.py start`

- PRD decisions are closed (system daemon kept; status service row ignored).
- `design.md` / `implement.md` exist.
- `implement.jsonl` / `check.jsonl` have real spec + research rows (not only `_example`).
