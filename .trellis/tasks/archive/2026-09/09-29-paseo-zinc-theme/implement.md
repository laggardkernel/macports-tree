# Implement: paseo-server git-source Zinc theme

## Checklist

1. Add `devel/paseo-server/files/patch-dark-theme-zinc.diff` (one-hunk `theme.ts`).
2. Rewrite `devel/paseo-server/Portfile` source/build as in `design.md`. Keep plist/notes/livecheck.
3. `port lint --nitpick` in `devel/paseo-server`; inspect output, not only exit status.
4. Repo-root temporary `portindex -e -o "$(mktemp -d)" .`
5. Apply patch via MacPorts extract/patch (`port patch`) against the GitHub archive; inspect `theme.ts`.
6. Do not `git add` / commit. Warn that `*.diff` may be hidden by `.gitignore`.

## Validation

```sh
cd devel/paseo-server && port lint --nitpick
tmp=$(mktemp -d); portindex -e -o "$tmp" .; rc=$?; rm -rf "$tmp"; exit $rc
cd devel/paseo-server && port patch
```

Full `port build` is the real web-ui proof; skip if the environment cannot afford Expo export. State that limitation.

## Rollback

Leave files unstaged; operator can discard the Portfile diff and untracked patch.

## Risky files

- `devel/paseo-server/Portfile` — source identity + entire build phase.
- `devel/paseo-server/files/patch-dark-theme-zinc.diff` — ignored until force-add.
