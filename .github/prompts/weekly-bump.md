You are maintaining the custom MacPorts tree `laggardkernel/macports-tree` on branch `master`.
Follow `AGENTS.md` and `.trellis/spec/maintenance/updates-and-indexes.md` for repository conventions.

## Input
Read `/tmp/livecheck-updates.txt` (outdated ports/subports) and `/tmp/livecheck-raw.txt` (full `port livecheck` output including any errors).

## Step 1: Bump Versions
For each outdated port/subport in `/tmp/livecheck-updates.txt`:
1. Update the upstream version specifier (`github.setup`, `go.setup`, or explicit `version`) and reset that port/subport's `revision` to `0`.
2. Handle special Portfiles carefully:
   - **Multi-subport Portfiles** (`net/sing-box-ref1nd/Portfile`, `sysutils/tmux-custom/Portfile`): update only the subport block(s) reported outdated, resetting only that subport's `revision` to `0`.
   - **`tmux-devel-custom`**: update `github.setup tmux tmux <40-char-sha>` AND update the `YYYYMMDD` prefix in `version YYYYMMDD-[string range ${github.version} 0 6]` using the commit's date from `gh api repos/tmux/tmux/commits/<sha>`.
   - **`www/caddy-custom`**: when `caddy-custom` is bumped, also check `gh api repos/caddyserver/xcaddy/releases/latest` and update `set xcaddy_version` if newer.
3. Preserve `checksum.skip yes` (do NOT add `checksums` blocks).
4. Never touch `net/openvpn2-service` or `net/tailscale-service` (local launchd wrappers).

## Step 2: Major / Minor Investigation & Build/Run/Patch Audit
Classify each bumped port/subport as `major`, `minor`, `patch`, or `commit/date`.
For **every `major` or `minor` update** AND **every bumped port that has `patchfiles` (`files/patch-*.diff`)**:
1. Fetch upstream release notes covering ALL releases between `old_version` and `new_version` using `gh api repos/<owner>/<repo>/releases` (authenticated via `GH_TOKEN`) or `curl`.
2. Inspect `gh api repos/<owner>/<repo>/compare/<old>...<new>` for changes in build files (`go.mod`, `package.json`, `Makefile`, `CMakeLists.txt`, `configure.ac`), CLI flags, or files targeted by local patches.
3. Audit **build steps** (Go/Node/Python/toolchain versions, dependencies, variants, configure/build args, `PortGroup` usage) and **run steps** (`files/*.plist` launchd templates, helper scripts, `notes`). Update them directly if clearly required by upstream changes.
4. Audit **patches** (`files/patch-*.diff`):
   - Refresh index (`portindex -e .`) and run `sudo port -d patch <portname>` (then `sudo port clean <portname>`).
   - If patching fails, inspect the extracted upstream source (`sudo port -d extract <portname>`) and either:
     - **Rebase the existing patch file** in place so `sudo port -d patch <portname>` succeeds cleanly, OR
     - **Remove the obsolete patch** (delete file and remove from `patchfiles`) if upstream merged/replaced the behavior.
   - If the fix is ambiguous, revert that patch edit and clearly mark `[MANUAL REVIEW REQUIRED]` in `/tmp/pr-body.md`.
   - Edit existing tracked patch files in place whenever possible (note: `.gitignore` ignores new `*.diff` files).

## Step 3: Write PR Summary to `/tmp/pr-body.md`
Write a clean Markdown document to `/tmp/pr-body.md` with these sections:
1. `## Weekly Version Bump Summary` — Markdown table: `Port | Old -> New | Bump Kind | Build/Run Impact | Patch Status`
2. `## Major & Minor Release Analysis` — One subsection per `major`/`minor` (or patched) port with:
   - **What's New**: concise bullet summary of new features, breaking changes, and deprecations.
   - **Build Steps**: updated or verified no change needed (with brief reason).
   - **Run Steps / Plist**: updated or verified no change needed (with brief reason).
   - **Patches**: `port patch` result, rebase summary, or `N/A`.
3. `## Livecheck Errors & Manual Review Items` — Any livecheck errors or `[MANUAL REVIEW REQUIRED]` flags (or `None.`).

## Strict Boundaries
- Modify ONLY files under `<category>/<port>/Portfile`, `<category>/<port>/files/*`, or `_resources/` (plus write `/tmp/pr-body.md`).
- Do NOT edit `.github/`, `.trellis/`, or `AGENTS.md`.
- Do NOT run `git add -f .`, `git commit`, or `git push`.
