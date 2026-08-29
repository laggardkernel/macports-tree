# grok2api 2xx account cooldown policy

The `grok2api` and `grok2api-devel` ports unconditionally suppress account
health changes caused after an upstream 2xx response. Upstream has no single
configuration switch that covers every affected path, so the ports carry
`patch-disable-2xx-account-cooldown.diff`.

No cooldown setting is required to enable this downstream policy. Values such
as `qualityGuard.requestRetry.idleAccountCooldown` and `accountCooldown` cannot
re-enable the suppressed 2xx account penalties in these patched ports.

## Covered 2xx paths

The patch suppresses account health changes for these current outcomes after a
successful upstream response:

- `upstream_stream_interrupted` and `upstream_stream_incomplete`;
- `upstream_stream_idle_timeout`, whether output was observed or not;
- `upstream_response_empty`, including non-streaming empty responses;
- an idle or empty response while the quality guard inspects a stream;
- a missing-thinking quality result, including its later second-strike account
  disable action.

These paths do not update the account failure count, `cooldown_until`,
`last_error`, selector health, or missing-thinking strike state. Error
classification, audit records, the response returned to the client, hosted-tool
replay protection, and same-request account failover remain unchanged.

Because the account stays eligible for later requests, a repeatedly broken
account can be selected again, especially when it is the only account in its
pool.

## Preserved behavior

The handed-off response finalizer checks the actual upstream HTTP status. If a
body failure follows a non-2xx response, it uses the existing account failure
path instead of the suppressed post-success path. Other non-2xx handling is
unchanged, including failures before a successful response, account 4xx and
429 responses, provider-wide 5xx handling, credentials and reauthentication,
quota/model blocks, and egress-node health.

Upstream cooldown configuration retains its original defaults and validation.
For example, `idleAccountCooldown` still defaults to `15m`. The
`qualityGuard.requestRetry.enabled` setting still controls stream withholding
and retry, but missing-thinking account cooldown/disable writes are always
suppressed by these patched ports.

## Existing state

Installing the patched package does not clear cooldowns already stored in the
database. After deployment, clear existing account cooldowns once through the
admin UI or the account endpoint:

```text
POST /api/admin/v1/accounts/:id/clear-cooldown
```
