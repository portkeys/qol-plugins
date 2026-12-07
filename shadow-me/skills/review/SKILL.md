---
name: review
description: Go through the shadow's calls one by one with the user, mark each agree or disagree, and turn the disagreements into rubric rules; suggests when a checkpoint is ready to move from shadow to auto. Use when the user runs /shadow-me:review, says "shadow review", "review my shadow" or "weekly review", or after a "Shadow review due" reminder. Do not change the rubric without the user's yes on each change.
---

# Shadow Me review

The review is how your shadow learns. It is a conversation, not a report: walk through the
decisions with the user, let them mark each one, then propose rule changes and apply only the
ones they agree to. In the first one or two weeks, while every checkpoint is in shadow mode,
this is the most important part of Shadow Me.

## 1. Load the decisions

Read `~/.shadow-me/decisions.jsonl` rows after the `ts` in `~/.shadow-me/review-cursor`
(missing → all rows). Rows with the same `id` are one decision; the last one wins. Skip
decisions still `escalated-waiting`; they wait for next time. Load tolerantly: a missing field
is `null`, not an error.

For each decision note: checkpoint, subject and what, mode, the gatekeeper's decision,
confidence, reason and concerns, the user's decision and comment, what was done, the evidence
file. If anything is known about what happened afterwards (a revert, a fix PR, a bug filed
against it, an incident), add it as `outcome`; for GitHub items, a quick `gh` look at later
commits and PRs touching the same files is enough. Otherwise `outcome: unknown`.

## 2. Headline, in chat

Two or three lines: number of decisions per checkpoint, how many the user and the shadow agreed
on (shadow mode), how many the shadow decided alone (auto mode), and whether anything went
wrong afterwards.

## 3. Go through them one by one

Order: decisions where the shadow's call differed from the user's first, then auto-mode decisions,
then low-confidence ones, then the rest; oldest first within each group. A shadow ESCALATE counts
as the same call when the user's final answer matched its recommendation.
For a long list, offer to batch the plain agreements ("12 more where you both said approve and
nothing went wrong; mark them all agree?").

Show each decision as a short card:

```
3/14 · merge · myapp#412 (add rate limit to login)
Shadow: APPROVE (high) — CI green, tests cover the limiter.
  concerns: touches auth code
You: block — "the limit applies to the admin login too, that's wrong"
After: fix pushed in #415, merged next day
Agree with the shadow? (agree / partly / disagree / unsure, and why)
```

Record the answer and the user's reason verbatim (`null` when they gave none). Then classify:

| bucket | meaning | suggests |
|---|---|---|
| right call | the shadow's call matched what turned out right | nothing, unless a noisy concern fired |
| over-cautious | it blocked or escalated, and the change was fine | narrow the rule that fired |
| missed | it approved, and a problem tied to this change showed up, or the user disagreed for a reason the shadow could have seen | a new BLOCK or ask-me rule, or sharpen one |
| wrong recommendation | it was right to ask, but what it recommended was wrong (`partly`) | a *My notes* bullet that shows the right call, so the next recommendation is better |
| unknown | no signal either way | maybe a new evidence item for that checkpoint |

Append the user's mark to the decision, as a new line with the same `id`:
`{"id":"...","review":{"verdict":"disagree","comment":"...","bucket":"missed","reviewed":"<date>"}}`.

## 4. Propose changes

After the walk-through, in this order:

1. **Misses**: one item each. The evidence, what happened, and a proposed rule in draft
   wording, placed in *Always BLOCK*, *When to ask me* or *Concerns*.
2. **Noise**: concern rules that fired often and never mattered, each with a proposal to narrow
   or drop it.
3. **Notes that keep firing**: a *My notes* precedent the shadow applied as a rule more than once
   should also be written as a rule in its section; propose that.
4. **The user's reasons** that are not yet in *My notes*, each as a proposed bullet:
   `- <date>, <subject> <checkpoint>: shadow said <X>; I did <Y> because <reason>. Rule: <rule>.`
5. **Graduation**: for each checkpoint still in `shadow`, the agreement rate over its reviewed
   decisions. If it has at least `review.graduate_after` decisions, agreement at or above
   `review.graduate_agreement`, and no miss in this review, suggest moving **that one**
   checkpoint to `auto`. Agreement = reviewed decisions marked `agree`, over all reviewed
   decisions on that checkpoint (`partly` and `unsure` count as not agreed). Never suggest more
   than one per review. Suggest moving a checkpoint
   back to `shadow` after a miss in `auto` mode that reached users.

If nothing needs changing, say "No rule changes proposed" and skip to step 6.

## 5. Apply only what the user agrees to

Go through the proposals one at a time: **codify**, **revise** (with their wording), or **leave**.
Then edit `~/.shadow-me/rubric.md`: the rules, the *My notes* bullets, and any `mode` change.
Show the diff in chat. If the rubric is kept in git, offer to commit it; never push without a yes.

## 6. Move the cursor

Write the `ts` of the newest reviewed decision to `~/.shadow-me/review-cursor`, whether or not
anything changed.
