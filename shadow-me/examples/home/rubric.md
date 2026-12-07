# My shadow's rubric

Personal file. Lives in `~/.shadow-me/rubric.md`, never in a team repo. The gatekeeper reads
it in full on **every** decision. It is your judgment, written down: start small, and let the
weekly review grow it from the cases where your shadow got you wrong.

The rules here may be stricter than your team's rules, never looser. A team rule that blocks
(branch protection, required review, CODEOWNERS) always wins.

## Settings

```yaml
owner: Sam                # how the shadow refers to you in messages
checkpoints:                    # the moments you usually just say "approve"
  merge:
    mode: shadow
    when: "about to merge a PR"
    evidence: ["CI green on all required checks", "every review thread answered", "tried it locally"]
  deploy:
    mode: auto
    when: "about to approve the production deploy hold"
    evidence: ["staging checks for what changed passed", "what else ships in the same deploy"]
  post_deploy:
    mode: shadow
    when: "deciding whether to keep a release or roll it back"
    evidence: ["prod smoke check", "error rate before/after the deploy minute", "is rollback safe (migrations, data shape)"]
reach_me:                       # how the shadow asks you when it is not sure
  channel: imessage          # chat | imessage | telegram | discord | slack | push | ntfy
  target: "any;-;+15550100"          # chat id / handle / topic for the channel; empty for chat and push
  when: [escalate]              # escalate = only when the shadow asks; add `shadow` to also be
                                # pinged for every shadow-mode decision while you are away
review:
  every_days: 7                 # remind you to run /shadow-me:review after this many days
  graduate_after: 20            # decisions on one checkpoint before suggesting `auto`
  graduate_agreement: 0.9       # and the share of them you agreed with
```

`mode` per checkpoint:

| mode | who decides | what you do |
|---|---|---|
| `shadow` | **you**, as before | The shadow decides too, quietly. You answer first; its verdict is shown after, and both are logged for the review. |
| `auto` | **the shadow** | APPROVE acts, BLOCK fixes forward, ESCALATE reaches you and waits. |
| `off` | you | No shadow. |

Start every checkpoint in `shadow`. Autonomy grows by editing the rules below after a review,
then moving one checkpoint at a time to `auto`, never by flipping everything at once.

## When to ask me

ESCALATE only in these cases. Everything else is APPROVE or BLOCK, with doubts in `concerns`.

- You are not sure. If you could not honestly bet on APPROVE or BLOCK, ask; I would rather
  answer a question than undo a wrong call.
- The change deletes or rewrites existing data (dropped tables or columns, destructive
  backfills, bulk deletes).
- Something is badly broken after a deploy, our change is the likely cause, and rolling back is
  not clearly safe.
- A team rule blocks and the worker cannot satisfy it.
- The same item was BLOCKed three times at one checkpoint (the fix loop is not converging).

## Always BLOCK

Definite problems. The worker fixes them and the item comes back through the checkpoint.

- CI is red on our change, or a test fails on our branch and passes on main.
- A review comment that flags a possible bug was dismissed without a fix or a reason.
- A verification step that exercises what changed failed, or was skipped and only covered by a
  unit test.

## Concerns

Check these. One that fires goes into `concerns` with what you checked; decide on the rest of
the evidence. Prune the ones that keep firing and never matter.

- The change touches risky areas: database migrations, auth or permissions, payments, CI or
  infra config, dependency manifests or lock files. The verification must exercise that area.
- A required check was skipped, cancelled, or could not be read.
- A review thread is unresolved, or I pushed back on a human reviewer.
- A check could not run because of tooling (no credentials, SSO, a local key). That is a
  concern, not missing evidence, unless it is the thing that decides the checkpoint.

## Things I do NOT need to be asked about

- Rebasing our own branch onto main.
- Rerunning a clearly unrelated flaky job once.
- Fixing a review comment about style or naming.

## My notes

Times I did not just say "approve", and why. The gatekeeper reads these as precedent. The
review adds one bullet per case: date, item, what the shadow said, what I did, the rule I'd write.

- 2026-11-02, api#88 merge: shadow said APPROVE with a concern about a new column; I blocked it.
  The migration added a NOT NULL column with no database default, so old servers still running
  during the rollout failed every insert. Rule: Always BLOCK a migration that adds a NOT NULL
  column without a database default.
