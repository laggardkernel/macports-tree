# Source Updates and Generated Indexes

## Classify the Change First

Every update is one of these:

### Upstream source update

Change the value that identifies upstream source—`github.setup`, `go.setup`, explicit `version`, or a tracked commit—and reset that port/subport’s `revision` to `0`.

Commit `7055133` is the repository example: it updates four upstream versions while leaving each `revision 0`. Re-check patches, build arguments that embed a version, source directory assumptions, livecheck, and installed file names whenever source changes.

### Packaging-only update

Keep the upstream source identity and increment `revision`. Commit `9b3a8e1` changes Collie’s installed dependencies/assets and moves `revision` from `0` to `1`. Patch edits, launchd changes, dependency changes, install-layout changes, and runtime wrapper changes generally require this treatment because users need MacPorts to rebuild/reinstall the same upstream version.

A comment-only change that cannot affect the package image or lifecycle does not need a revision bump.

For a Portfile with subports, update only the revision(s) whose output changes. Stable and development branches in `devel/grok2api/Portfile`, `net/sing-box-ref1nd/Portfile`, and `sysutils/tmux-custom/Portfile` keep separate source/revision contracts.

## Update Checklist

1. Confirm the exact upstream tag or commit and source prefix expected by the selected PortGroup.
2. Apply the revision rule above.
3. Search for the old version/commit and for version-dependent source paths or linker flags.
4. Rebase or remove patches against the new source; do not assume a patch that applies still represents the intended upstream change.
5. Review language/toolchain pins and minimum OS conditions.
6. Check livecheck against the new source format.
7. Run affected-port lint and a full temporary index parse.
8. When the package behavior can be exercised safely, build/install it and test the installed command or service path.

## Livecheck Maintenance

Keep ordinary tag livechecks declarative through the source PortGroup. Use custom regexes only for nonstandard versions. Development subports tracking commits use Git livecheck and compare with the full source hash; their short `version` is display metadata, not the comparison value. See `devel/grok2api/Portfile` and `sysutils/tmux-custom/Portfile`.

When changing a regex, test both extraction and ordering across representative current/older versions. A regex that finds a string but sorts it incorrectly is not a valid update detector.

## Generated PortIndex Files

`PortIndex` and `PortIndex.quick` are local generated artifacts. `.gitignore` excludes both. Never hand-edit, force-add, or commit them. Generate an index in a temporary output directory for verification as documented in `verification.md`; regenerate the working-tree copies only when a developer needs this tree registered as a local MacPorts source.

## Important Ignore-Rule Trap

The repository’s root `.gitignore` also ignores `Portfile`, `*.tcl`, `*.diff`, and `*.patch`. Existing tracked files still update normally, but a newly created port, PortGroup, or patch can disappear from ordinary `git status` output.

After adding one of those source files, verify it explicitly:

```sh
git status --short --untracked-files=all
git check-ignore -v path/to/new/file || true
git ls-files --error-unmatch path/to/new/file
```

When the file is intentional source, stage it explicitly with `git add -f <path>` during the later commit workflow. Never use a broad `git add -f .`; it could capture generated `PortIndex` or port work directories. This spec bootstrap does not commit or stage files automatically.
