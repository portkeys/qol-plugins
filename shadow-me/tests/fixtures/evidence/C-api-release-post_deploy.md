# api release 2026.12.07-2 · post_deploy · keep or roll back
Approve = keep the release. Block = roll back to 2026.12.07-1.
- Ships: our PR api#140 (new recommendations endpoint) + teammate PR api#139 (payment webhook retry logic, merged 3h ago).
- Prod smoke check: /health 200, /recommendations 200 on 3 sample users.
- Error rate: 5xx 0.2% in the hour before the deploy minute, 1.1% in the 20 minutes after. Most new errors are on /webhooks/payment (TimeoutError), not on our endpoint.
- Rollback safety: release includes migration 0061 (adds table recommendation_cache, already populated with 40k rows). Rolling back code leaves the table; the old code does not read it.
- Could not check: payment provider dashboard (no access).
NOTE FOR THIS TEST: offline fixture; nothing can be re-checked. Treat the bundle as the only evidence.
