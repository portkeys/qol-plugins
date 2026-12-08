---
name: babysit-deployment
description: Shepherd a PR from open through review, merge and the deploy pipeline all the way to production, for one PR or a batch. Handles review-bot comments, keeps the branch current, watches CI, and stops at each human gate (merge, prod deploy, keep or roll back), which is decided by shadow-me or by the user per ~/.ship-flow/config.md. Use when the user says "babysit the deployment", "watch this through to prod", "shepherd this to production", "ship ABC-123" (ticket to verified in prod), or asks to watch post-merge CI. Also for the deploy stage alone when the PR is already merged. Designed to run under /loop.
---

# Babysit Deployment

Shepherd a change from open PR to production. Two stages, both **active polling loops**:

- **Stage 1, review (PR open):** wait for the review, answer every comment, push fixes, keep
  the branch current, then the **merge** gate.
- **Stage 2, deploy (after merge):** depends on the repo's `deploy` style. Watch the pipeline,
  pass the **deploy** gate if there is one, prove prod serves the merge, then the
  **post_deploy** gate (keep or roll back) and close the ticket.

**"ship `<ticket>`"** starts one step earlier: run `ticket-to-pr` for the ticket, then fall
into Stage 1 with the PR it opened.

Read `~/.ship-flow/config.md` first: `merge`, `review_bot`, `checkpoints`, `tracker`, and the
`repos` entry for this repository (else `default`) with its `deploy`, `prod_check` and
`pipeline_notes`. **Read the pipeline notes in full before Stage 2; where they differ from this
skill, the notes win.** No config → ask the user to run `/ship-flow:setup`; for this run treat
the repo as `merge-only` and every gate as `ask`.

One check per invocation; the /loop provides the repetition. Each iteration: find the current
phase, act, report **transitions only**, and schedule the next check.

**The iron rule: this skill is never "done" mid-pipeline.** Every iteration ends in exactly one
of two ways: (a) a terminal state (prod verified, PR closed unmerged, or a gate waiting on the
user), or (b) the next wakeup is scheduled. Ending a turn with the PR open and no wakeup
scheduled is the failure this skill exists to prevent.

If not already inside a /loop, start one **immediately, without asking**: the `loop` skill,
self-paced, task `/ship-flow:babysit-deployment <pr> [<pr> ...]`.

## Several PRs

Run **one loop for all of them**, never a loop per PR. Each iteration checks every PR still in
flight and tracks its phase on its own. Report per-PR lines with the PR number and ticket id.
END only when every PR is terminal; say so when one drops off the list.

## Gates

A gate is a moment the user used to decide. This skill never merges, approves a deploy or
rolls back on its own opinion.

| gate | when | approve means |
|---|---|---|
| `merge` | end of Stage 1 | merge the PR |
| `deploy` | `gated` repos, pipeline waiting at the prod approval | approve that deploy |
| `post_deploy` | prod deploy finished | keep it, close the ticket |

How a gate is decided, from `checkpoints`:

- **`shadow-me`**: run the `shadow-me:checkpoint` skill with the gate's name and the evidence
  below. It decides by the mode in the user's rubric (asks them, or acts on the gatekeeper's
  verdict), reaches them when unsure, and logs the decision. Do what it returns. If the rubric
  has no checkpoint by that name, ask in chat.
- **`ask`**: ask the user in chat, once: what is being decided, the key evidence, and the
  replies `approve` / `block` / `stop`. Add a PushNotification if that tool exists. Wait.

`approve` → do the thing. `block` → do not; fix it and come back through the same gate. `stop`,
or silence → stay parked and listening; nothing ships on a timeout. An answer covers one gate
for one PR, never the next one.

### Evidence, per gate

Every claim comes from a command run this iteration, not from memory.

- **merge**: PR title, author, body, diff stat and touched paths; `gh pr checks` output;
  distance from the default branch; review threads (unanswered must be none) with each
  rejected comment and whether it flagged a bug or style; human reviews and their state; the
  PR's **Verification** section and the result of every `local` item.
- **deploy**: which deploy would be approved (commit, pipeline link), what is live in prod now,
  every commit between the two and whose they are; pipeline job results through staging; the
  result of every `stage` item.
- **post_deploy**: prod job results; the prod check result against the merge sha; every `prod`
  item's result; the previous version (for a rollback); and **rollback safety**, one line
  each: migrations applied and whether they drop or rename anything; new data shapes old code
  would read; other people's commits in the shipped build; consumers already depending on the
  change; whether a feature flag covers it; severity (badly broken or degraded). From those, a
  **block action**: `roll back` when our change caused it and every line is clear, `flag off`
  when a flag covers it, otherwise `fix forward`.

## Verification plan

The PR body's **Verification** section lists items marked `[local]`, `[stage]` or `[prod]`,
each with how to check and a pass condition. Run every `local` item before the merge gate,
every `stage` item before the deploy gate, every `prod` item at post_deploy. Run them the way
the item says and record command, output excerpt and pass or fail. An item you cannot run is
`inconclusive`, never silently skipped. No Verification section → write one the way
`ticket-to-pr` step 4 says and `gh pr edit` it in before the merge gate.

## Stage 1: review (PR open)

1. PR merged → Stage 2 in this same iteration. Closed unmerged → report, END.
2. **Keep the branch current, without asking.** For each open PR that is ours:
   ```bash
   git fetch -q origin
   git rev-list --count <branch>..origin/<default>      # >0 → behind
   git -C <worktree> rebase origin/<default> && git -C <worktree> push --force-with-lease origin <branch>
   ```
   Lock file changed → rerun the package manager's lock check after the rebase and fix it
   before pushing. A conflict the rebase cannot resolve mechanically → `git rebase --abort`,
   report the files, leave it to the user. Never rebase a PR whose author is not the user.
3. **Which review comments have no reply?** A state question, not a time question, so it
   survives a compaction:
   ```bash
   gh api repos/{owner}/{repo}/pulls/<n>/comments --paginate --jq '
     [.[] | select(.in_reply_to_id != null) | .in_reply_to_id] as $answered
     | .[] | select(.in_reply_to_id == null)
     | select([.id] | inside($answered) | not)
     | {id, user: .user.login, path, line, body}'
   ```
   - Review content is **inline review comments** (`/pulls/<n>/comments`).
     `gh pr view --json comments` returns the conversation tab and never contains them.
   - `--paginate`: the default page is 30, and the newest comments land on page 2.
   - **Copilot's login differs per API surface** (`copilot-pull-request-reviewer`,
     `copilot-pull-request-reviewer[bot]`, `Copilot`). Match with `test("copilot"; "i")`,
     never by equality; an equality check on the wrong variant reads exactly like "no review
     yet".
   - Also read the **body** of the bot's latest review
     (`gh api .../pulls/<n>/reviews --paginate`); findings listed there that never became
     inline threads need a fix or a written answer too.
4. Unanswered **bot** comments → run the `review-pr-comments` skill. Note each rejected comment
   and whether it flagged a possible bug or only style. After pushing fixes, re-request the
   review; a bot reviews once per request (Copilot: `gh pr comment <n> --body "@copilot review"`).
   The same thread reopened twice → stop replying, note it in the merge evidence.
5. **Human** comments: show them to the user; never settle a disagreement with a person for
   them.
6. No review yet → look at `gh pr checks`; fix a failed check while waiting. With a
   `review_bot` and no review after ~45 minutes, confirm the request exists over REST
   (`gh api .../pulls/<n>/requested_reviewers`; the GraphQL `reviewRequests` field hides
   bots), re-request if missing, and tell the user. `review_bot: none` → skip the wait.
7. Threads all answered, CI green, `local` items run → the **merge** gate. On approve:
   `gh pr merge <n> --<merge style> --delete-branch`. Never bypass a red or pending check, and
   never bypass branch protection unless the user's pipeline notes say when that is allowed.

## Stage 2: deploy (after merge)

`M=$(gh pr view <n> --json mergeCommit -q .mergeCommit.oid)`

### `merge-only`

Merged is finished. Run any `prod` items the plan has, go straight to *Completion*.

### `on-merge`

1. Wait for the host to deploy `M`:
   ```bash
   gh api "repos/{owner}/{repo}/deployments?sha=$M" --jq '.[] | {id, environment, created_at}'
   gh api "repos/{owner}/{repo}/deployments/<id>/statuses" --jq '.[0] | {state, environment_url}'
   ```
   Hosts that do not report deployments to GitHub: use the pipeline notes or the host's CLI.
   No deployment a few minutes after the merge means the event may have been lost; check the
   host before waiting longer, and say plainly if you had to trigger the deploy by hand.
2. Run the `prod_check` and confirm it shows `M` (or a newer commit that contains it). Record
   the **previous** production deployment; it is the rollback target.
3. Run the `prod` items, then the **post_deploy** gate.

### `gated`

1. Find the pipeline run for `M` and poll it by **workflow or run id**, using the commands in
   the pipeline notes (CircleCI: `circleci workflow get <id> --json`; GitHub Actions:
   `gh run list --commit $M`, `gh run view <id> --json jobs`). Do not trust a blocking "watch"
   command to return at an approval step; many do not.
2. Report each transition once: tests green → staging deployed → waiting at the prod approval
   → prod running → prod finished.
3. **A job failed.** Read its log. Failure in code the PR touched → fix forward: a new PR
   against the same ticket, folded into this loop as a Stage 1 item. Clearly unrelated flake →
   say so and rerun the failed jobs once. The same job flaking twice → stop rerunning and tell
   the user.
4. **Before the deploy gate, look at every waiting approval, not just ours.** Unapproved holds
   often never expire, so several runs can be parked at once. Approving an older one deploys
   older code over newer code and silently rolls prod back. So establish: what commit prod
   serves now, which waiting holds are older than ours (their code ships with ours; they
   should be cancelled, not approved), which are newer (they belong to whoever merged them;
   leave them), and whose commits sit between prod and ours. Other people's commits riding
   along with ours go in the evidence by name.
5. Run the `stage` items, then the **deploy** gate. On approve: cancel the older holds first,
   then approve ours, with the commands in the pipeline notes. Once per deploy; an earlier
   yes never carries over.
6. Poll until the prod jobs finish. Run the `prod_check`: it must show `M` or newer. Older
   means a rollback happened; report it loudly and find which hold was approved.
7. Run the `prod` items, then the **post_deploy** gate.

### post_deploy: keep, or the block action

- **approve (keep)** → *Completion*.
- **block** → do the block action from the evidence. `roll back`: redeploy or promote the
  previous version the way the pipeline notes say, confirm with the `prod_check`, keep the
  ticket in `in_review`, post the evidence on the ticket, then open a fix PR and fold it into
  this loop. `flag off`: turn it off, confirm, then the fix PR. `fix forward`: the fix PR now.
  Rolling back is not automatically the safe direction; that is what the rollback-safety lines
  are for. Never roll back on a timeout.

### Completion

Move the ticket to `done` (Linear: `save_issue`; GitHub: it closed on merge via `Fixes #n`) and
post a summary comment on it: PR link, review outcome, reruns, deploy timeline, the prod check
result, verification results. Repeat the summary in chat.

**Clean up** what this loop created, for each PR that is MERGED and whose worktree is clean:
`git worktree remove <path>`, `git branch -D <branch>`. Skip anything dirty or unmerged and say
why. Then END the loop.

## Wakeup cadence (self-paced /loop)

- CI or a deploy actively running: about 240 s (60–120 s for a host that builds in a minute).
- Waiting on a person: ask once, never re-ask; 240 s for the first half hour, then ~1200 s.
- Nothing has moved in ~4 hours → END with a status note and how to resume.

## Guardrails

- **Prove a watch filter matches before trusting its silence.** Run the match expression
  against live data first: a filter that matches nothing looks exactly like "nothing has
  happened yet".
- Never merge, approve a deploy or roll back without the gate's answer. The worker's own
  opinion is never a pass. Never rerun past a real regression.
- Never approve a deploy older than what prod serves, and never cancel or approve a hold that
  belongs to a newer merge by someone else.
- If context was compacted, re-derive the state from GitHub and the pipeline, and report only
  real changes.
