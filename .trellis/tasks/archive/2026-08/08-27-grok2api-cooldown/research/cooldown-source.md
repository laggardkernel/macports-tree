# Research: grok2api account cooldown source behavior

- Query: Can account cooldowns caused by `upstream_stream_interrupted`, stream idle timeouts, and empty upstream responses be disabled completely, and what is the narrowest source patch?
- Scope: external source plus local static analysis
- Date: 2026-08-27

## Findings

### Source revision

- Repository: `https://github.com/chenyme/grok2api.git`
- Inspected clone: `/tmp/grok2api-source.lP1Dms/repo`
- Branch: `main`
- Pinned SHA: `62d2775cb3cd5196cc885dd98e323c90afeda023`
- Version file: `v3.1.5`
- Live remote verification on 2026-08-27 returned the same `main` SHA. The
  2026-08-25 merge commit is `Merge pull request #1009 from chenyme/gateway`;
  its body is `fix: cool accounts after non-streaming idle responses`:
  `https://github.com/chenyme/grok2api/commit/62d2775cb3cd5196cc885dd98e323c90afeda023`.

### Configuration cannot disable these cooldowns

- `qualityGuard.requestRetry.enabled` only gates quality-stream withholding/retry in `shouldHoldQualityStream`; the three account-health call paths use the runtime cooldown value even when `Enabled` is false (`backend/internal/application/gateway/quality_retry.go:288-305`, `backend/internal/application/gateway/service.go:1328-1337`). `TestGatewayNonStreamingEmptyIdleCoolsAccountAndSwitches` explicitly installs `Enabled: false` and still expects cooldown (`service_test.go:640-670`).
- `qualityGuard.requestRetry.idleAccountCooldown: 0s` does not mean disabled. The runtime normalizer changes any value `<= 0` to 15 minutes (`quality_retry.go:87-104`), and the stream penalty helper independently performs the same fallback (`service.go:1755-1764`). The config comment states that zero uses 15 minutes (`config.go:297-300`).
- A nonzero `idleAccountCooldown` is validated to 1 minute through 168 hours; zero is accepted only as the default sentinel (`config.go:806-810`, `config_test.go:231-259`). Therefore one minute is the smallest configurable idle/empty cooldown, not zero.
- `routing.cooldownBase` cannot disable it either: routing validation requires a positive value (`config.go:669-670`), and `upstream_stream_interrupted` uses the fixed `softNetworkCooldown = 5s`, not `cooldownBase` (`selector.go:61-64`, `selector.go:1204-1227`).
- `accountCooldown` is the separate missing-thinking strike policy and does not control these stream failures (`quality_retry.go:47-50`, `service.go:1624`).

Conclusion: current `main` has no config-only way to disable the named account cooldowns completely.

### Exact production paths

All ordinary HTTP inference account writes for post-success stream/body failures converge on `Selector.MarkFailureAfterSuccess`, and there are exactly three non-test callers:

1. Handed-off response finalization (`service.go:1065-1082`). `isUpstreamStreamFailure` includes `upstream_stream_incomplete`, `upstream_stream_interrupted`, `upstream_stream_idle_timeout`, and `upstream_response_empty` (`service.go:1746-1753`). Interrupted/incomplete and non-empty idle failures produce status/retry `(0, 0)`, which becomes the fixed 5-second soft cooldown. Truly empty idle and empty responses produce 504/502 plus `idleAccountCooldown` (`service.go:1755-1766`).
2. A successful response header followed by a non-streaming idle/empty body error (`service.go:1310-1349`). `upstreamResponseErrorHealthPenalty` classifies empty EOF and idle errors; a partial idle returns `(0, 0, true)` and therefore still receives the 5-second soft cooldown (`service.go:1768-1787`). `responseFailure` separately preserves hosted-tool replay safety.
3. Quality-peek idle or empty failure (`service.go:1584-1617`). This path calls `MarkFailureAfterSuccess` with status 504 and `IdleAccountCooldown` before rotating to another account.

`MarkFailureAfterSuccess` resets the failure baseline and calls shared `markFailure` (`selector.go:1190-1205`). `markFailure` computes the cooldown, writes `failure_count`, `cooldown_until`, and `last_error` through `AccountRepository.UpdateHealth`, then publishes an in-memory routing invalidation (`selector.go:1205-1240`; `infra/persistence/relational/account_repository.go:2192-2214`). Candidate acquisition rejects an account while `CooldownUntil` is in the future (`selector.go:1968-1973`).

The HTTP transport maps stream read failures to `upstream_stream_interrupted` and idle/empty failures to their dedicated codes (`transport/http/inference/handler.go:1298-1326`). The voice-WebSocket handler also emits `upstream_stream_interrupted`, but its finalizer records metrics/audit only and does not call `MarkFailureAfterSuccess` or `UpdateHealth` (`transport/http/inference/voice_ws_handler.go:106-115`; `application/gateway/voice_ws.go:227-276`).

### Final downstream patch boundary

The approved packaging policy is unconditional and has three source changes:

1. `Selector.MarkFailureAfterSuccess` returns `nil`, suppressing every current
   post-success stream/body account health mutation.
2. `Service.applyMissingThinkingPenalty` has an empty body, suppressing both
   the first missing-thinking cooldown and the later second-strike account
   disable action.
3. The handed-off finalizer checks `response.StatusCode`; a body failure after
   a non-2xx response calls the existing `selector.markFailure` path, while a
   2xx response uses the no-op `MarkFailureAfterSuccess` path.

These are the smallest shared owners that satisfy the literal all-2xx policy.
Do not no-op lower-level `markFailure`: it is shared by `MarkFailure`,
`MarkFailureAfterSuccess`, and `markSoftFailure` (`selector.go:1186-1205`), so
that broader change would suppress unrelated account-scoped and transient
HTTP/network protections.

No configuration, normalization, validation, selector state, or stream-penalty
changes are needed. Upstream cooldown defaults and positive/zero duration
semantics remain intact, but cannot re-enable the two unconditional no-op
boundaries in the patched ports.

### Patch caveats and side effects

- `MarkFailureAfterSuccess` does not receive the error category, only status and duration. A no-op therefore also disables the current 5-second cooldown for `upstream_stream_incomplete` and any future 2xx caller added to this method.
- The finalizer's explicit `response.StatusCode` bypass is required because a handed-off non-2xx body can use the same stream-failure codes. That path retains the original `markFailure` write.
- Same-request behavior remains bounded because the selected account is added to `excluded` before the upstream call (`service.go:1248-1267`). Cross-request isolation disappears, so a repeatedly broken account remains eligible for the next request and may be selected repeatedly, especially in a single-account pool.
- For a handed-off 2xx stream and quality-peek path, `markSuccess` runs before the later failure (`service.go:1584-1587`) and clears prior transient health (`selector.go:955-980`). With the no-op patch, the account remains healthy after interruption/idle.
- No cooldown row, failure count, `last_error`, or health invalidation is written for these cases. Audit failure codes and response errors remain because those are independent of account health (`service.go:1070-1090`, `service.go:1789-1794`).
- Existing database cooldowns are not cleared by deploying the patch. Clear each current account through `POST /api/admin/v1/accounts/:id/clear-cooldown`; the service resets failure count and timer and publishes the health invalidation (`transport/http/account/handler.go:168`, `application/account/service.go:2301-2316`). Toggling account enabled state does not clear cooldown (`transport/http/account/handler.go:311-313`).
- The existing success log branches at `service.go:1333-1337` and `service.go:1607-1611` still say health retry/cooldown after the shared no-op. The minimal downstream patch leaves those diagnostic messages unchanged.
- Missing-thinking classification, retry, and audit behavior remain, but the downstream no-op suppresses both account cooldown and account disable writes regardless of `accountCooldown`.

### Tests affected or needed

Direct expectation updates for the no-op patch:

- `TestMarkFailureSoftNetworkCooldown` (`selector_test.go:1639`): preserve assertions for ordinary `MarkFailure`/`markSoftFailure`, but change only the `MarkFailureAfterSuccess` portion to assert no health mutation.
- `TestGatewayFailsOverBeforeReturningBody` (`service_test.go:159`): its final section currently blocks and expects the finalizer's idle health write and about 15 minutes of cooldown (`service_test.go:402-451`). It should instead assert finalization releases the lease without an account-health write/cooldown.
- `TestGatewayNonStreamingEmptyIdleCoolsAccountAndSwitches` (`service_test.go:597`): retain two-account failover and the one-attempt hosted-tool safety assertion, but expect no persisted cooldown/failure count.
- `TestAttemptLoopQualityHold` (`quality_retry_test.go:1097`): its empty-stream account assertion currently expects a 15-minute cooldown; update it to expect no cooldown while retaining retry behavior.
- Missing-thinking attempt-loop tests that expect `lastErrorMissingThinking`, a
  cooldown, or later account disable must instead assert that classification,
  retry, and audit behavior remain without an account health mutation.
- A focused finalizer test must cover both branches of the actual status check:
  2xx uses the no-op, while non-2xx still persists the ordinary failure.

Regression tests that should remain passing because classification/protocol behavior is intentionally unchanged:

- `TestAuditRequestSucceeded`, `TestIsUpstreamStreamFailureIncludesIdleTimeout`, `TestStreamFailureHealthPenaltyOnlyLongCoolsTrulyEmptyIdle`, and `TestUpstreamResponseErrorHealthPenaltyDistinguishesPartialIdle` (`service_test.go:4645-4725`).
- `TestNonStreamingEmptyAndIdleResponsesFailBeforeCommittingSuccess` and stream-copy abort tests in `transport/http/inference/handler_test.go`.
- `TestTransportUpstreamFailureClassifiesProviderStreamIdleTimeout` and `TestTransportUpstreamFailureClassifiesEmptyResponse` in `failure_test.go`.

The parent session ran the focused existing tests below against the unmodified
temporary clone with task-specific Go caches; they passed:

```text
go test ./internal/application/gateway \
  -run 'TestGatewayNonStreamingEmptyIdleCoolsAccountAndSwitches|TestStreamFailureHealthPenaltyOnlyLongCoolsTrulyEmptyIdle|TestMarkFailureSoftNetworkCooldown' \
  -count=1
```

### Files found

- `backend/internal/application/gateway/service.go` - the three production call paths, error-code classification, and same-request retry behavior.
- `backend/internal/application/gateway/selector.go` - shared health mutation and routing exclusion behavior.
- `backend/internal/application/gateway/quality_retry.go` - runtime normalization and the limited meaning of `requestRetry.enabled`.
- `backend/internal/infra/config/config.go` - YAML fields, defaults, and validation.
- `backend/internal/infra/persistence/relational/account_repository.go` - durable health update and invalidation publication.
- `backend/internal/transport/http/inference/handler.go` - stream/idle/empty error-code origins.
- `backend/internal/application/gateway/voice_ws.go` and `backend/internal/transport/http/inference/voice_ws_handler.go` - voice-WebSocket code uses the same audit error string but does not cool the account.
- `backend/internal/application/account/service.go` and `backend/internal/transport/http/account/handler.go` - manual clearing of already persisted cooldown state.

### External references

- GitHub repository: `https://github.com/chenyme/grok2api`
- Verified commit: `https://github.com/chenyme/grok2api/commit/62d2775cb3cd5196cc885dd98e323c90afeda023`
- GitHub API endpoint used to verify current `main`: `https://api.github.com/repos/chenyme/grok2api/commits/main`

### Related specs

- `.trellis/spec/guides/cross-layer-thinking-guide.md` - used to trace config, runtime normalization, transport classification, application mutation, persistence, and routing consumption as separate layers.
- `.trellis/spec/guides/code-reuse-thinking-guide.md` - supports choosing the smallest existing shared owner after enumerating all callers.
- The local Trellis specs are otherwise MacPorts-tree-specific; there is no grok2api package spec.

## Caveats / Not Found

- This proves behavior in current upstream source at the pinned SHA, not the configuration, image tag, database rows, or deployed revision of any running grok2api instance.
- No supported configuration key that fully disables these cooldown categories was found.
- The three-hunk patch is deliberately a local-fork patch. A generally maintainable upstream feature would need an explicit policy flag or category-aware call-site guards plus config/runtime/API documentation and tests.

## Final downstream requirement (2026-08-30)

- The patched stable and devel ports always suppress account health mutations
  caused by a 2xx response; no configuration value is required and
  configuration cannot re-enable them.
- `Selector.MarkFailureAfterSuccess` and
  `Service.applyMissingThinkingPenalty` are unconditional no-ops.
- The handed-off finalizer uses the actual `response.StatusCode` to preserve
  existing `selector.markFailure` behavior for non-2xx body failures.
- Upstream `idleAccountCooldown`, `accountCooldown`, normalization, validation,
  and stream-failure penalty behavior remain unchanged.
- Error/audit output, within-request failover, hosted-tool replay protection,
  and non-2xx credential, rate-limit, quota, model, provider, and egress
  protections stay unchanged.
