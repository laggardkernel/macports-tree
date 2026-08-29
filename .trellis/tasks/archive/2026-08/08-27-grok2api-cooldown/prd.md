# Disable grok2api 2xx account cooldowns

## Goal

Package and document an unconditional downstream `grok2api` policy that
suppresses every account health change caused by a 2xx response while
preserving non-2xx account-health protections.

## Background

- The inspected upstream is `chenyme/grok2api` `main` at
  `62d2775cb3cd5196cc885dd98e323c90afeda023`, verified against the live remote
  on 2026-08-27.
- `devel/grok2api` packages stable `3.1.5` and that inspected `main` commit.
- Upstream has no configuration-only switch that disables every post-2xx
  stream/body and missing-thinking account penalty.
- The user chose an unconditional packaging policy instead of adding a runtime
  configuration mechanism.

## Requirements

- Apply `patch-disable-2xx-account-cooldown.diff` to both subports.
- Make `Selector.MarkFailureAfterSuccess` an unconditional no-op, covering all
  current post-success stream/body health callers.
- Make `Service.applyMissingThinkingPenalty` an unconditional no-op, covering
  both missing-thinking cooldown and later account disable actions.
- In the handed-off response finalizer, inspect the actual upstream status and
  route non-2xx body failures through the existing `selector.markFailure` path.
- Preserve upstream cooldown configuration, normalization, validation, and
  stream-penalty calculation unchanged.
- Preserve ordinary non-2xx `MarkFailure`, `markSoftFailure`, credential,
  rate-limit, quota, model, and egress protections.
- Document unconditional behavior, covered paths, exclusions, repeat-selection
  risk, and existing persisted cooldown handling in `docs/grok2api.md`.
- Keep stable and devel revisions at `1` for this packaging-only change.
- Keep the new implementation unstaged so the previously staged configurable
  implementation remains available for comparison.

## Technical Notes

- All current post-success stream/body account writes converge on
  `Selector.MarkFailureAfterSuccess`; no-oping lower-level `markFailure` would
  also suppress unrelated non-2xx protections.
- Missing-thinking uses a separate call chain and therefore requires its own
  no-op at `Service.applyMissingThinkingPenalty`.
- `MarkFailureAfterSuccess` does not itself know the response status. The
  finalizer status bypass prevents a non-2xx interrupted body from being
  accidentally suppressed by the shared no-op.
- Error classification, audit output, hosted-tool replay protection,
  same-request exclusion/failover, and response behavior remain unchanged.
- Existing persisted cooldowns require a one-time Clear cooldown action after
  deploying a patched build.

## Out of Scope

- Editing or pushing the upstream remote repository.
- Adding a configuration switch or changing cooldown duration validation.
- Building, installing, loading, or deploying the MacPorts package.
- Mutating live account state.
- Staging, unstaging, committing, or archiving the change before user review.

## Acceptance Criteria

- [x] The downstream patch contains only the three approved behavioral hunks.
- [x] All current 2xx-derived stream/body and missing-thinking account health
  changes are suppressed unconditionally.
- [x] A handed-off non-2xx body failure still uses `selector.markFailure`.
- [x] Upstream cooldown configuration and all other non-2xx protections remain
  unchanged.
- [x] The patch applies cleanly to stable `v3.1.5` and devel `62d2775`.
- [x] Patched source is gofmt-clean and passes compile, vet, and focused tests
  for all three hunks plus representative non-2xx protections.
- [x] `docs/grok2api.md`, both Portfile references, and revisions are correct.
- [x] MacPorts lint/index and working-tree whitespace checks pass; the prior
  staged patch retains its pre-existing `git diff --cached --check` findings.
- [x] The prior staged implementation is unchanged and the replacement remains
  unstaged for user review.

## Verification

- Applied the patch with `patch -p0` to stable `v3.1.5` and devel `62d2775`.
- On both revisions, focused tests covered the unconditional no-ops, the 2xx
  handed-off finalizer, and its preserved non-2xx branch.
- On both revisions, representative non-2xx 401/403, quota, and team rate-limit
  tests passed.
- The full gateway suite has only the expected obsolete cooldown assertions:
  `TestAttemptLoopQualityHold`,
  `TestAttemptLoopQualityHoldFailOpenKeepsSingleAccountBody`,
  `TestMarkFailureSoftNetworkCooldown`, and
  `TestGatewayFailsOverBeforeReturningBody` on both revisions, plus
  `TestGatewayNonStreamingEmptyIdleCoolsAccountAndSwitches` on devel.
- On both revisions, the gateway package compiled, `go vet` passed, and the
  three patched files were `gofmt`-clean.
- `port lint --nitpick` reported 0 errors and 0 warnings; temporary `portindex
  -e` parsed all 22 ports/subports with 0 failures; `git diff --check` passed.
- No build, install, activation, deployment, live-state mutation, staging,
  unstaging, commit, or archive operation was performed.

## Notes

- Lightweight, PRD-only packaging task.
- The explicit-`0s` implementation and its earlier verification results are
  superseded by this unconditional policy.
