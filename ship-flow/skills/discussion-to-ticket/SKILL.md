---
name: discussion-to-ticket
description: Turn the current conversation into a short, human-readable ticket (goal, tasks, acceptance criteria) plus a separate agent-notes comment holding the implementation detail and a verification plan. Works with Linear or GitHub Issues, per ~/.ship-flow/config.md. Use when the user says "create a ticket", "write this up as a ticket", "discussion to ticket", or wraps up a design or debugging discussion and wants it captured for ticket-to-pr.
---

# Discussion → Ticket

The ticket description is for a busy human. In thirty seconds they should know the problem, the
work, and how we know it is done. Everything an implementing agent needs beyond that goes in a
comment, not the description.

Read `~/.ship-flow/config.md` first (`tracker`). No config → ask the user to run
`/ship-flow:setup`, or which tracker to use this once.

## 1. Distill the conversation

Keep only the **final** decisions. Drop:

- superseded ideas and changed minds;
- how something was measured or discovered (tool names, calls, computed values);
- quoted reviewer comments; paraphrase the resulting requirement instead;
- things explicitly out of scope, unless one line prevents a likely mistake.

Several independent pieces of work → several tickets. One ticket = one PR.

## 2. Write the description

Target 80–150 words; hard cap 200.

```markdown
[One-line context: parent issue link, repo, surface. Optional.]

## Goal
One or two sentences: the problem or outcome, in product terms. Why, not how.

## Tasks
- 3–7 bullets, each a unit of work a reader can picture. Name the component or area, not the values.

## Acceptance criteria
- 2–5 observable checks a human can perform. Where to look, what they should see.
```

- Plain language a non-engineer teammate can follow. No code spans in Goal.
- No numbers unless they are the acceptance criterion itself.
- No "how this was found" or "not in this ticket" sections.
- Links (design, PR, doc) go inline where relevant, at most one per bullet.

## 3. Write the agent notes as a comment

After creating the ticket, add one comment titled **Agent notes**: file paths and component
names, exact values, sequencing, gotchas, and an explicit out-of-scope list. Bullets, no prose,
no conversation history.

End it with a **Verification plan**: the checks that prove the change works. `ticket-to-pr`
copies it into the PR and `babysit-deployment` runs it at its gates. For a low-risk ticket
where CI is enough, write `**Verification plan**: none beyond CI — <reason>`. Otherwise one
bullet per item, each with four parts:

```markdown
**Verification plan**
- [local] <what to check> — how: `npx playwright test e2e/cards.spec.ts` — pass: all specs green.
- [stage] <what to check> — how: browser walkthrough of <staging url> at 1440 wide — pass: every card in a row is the same height.
- [prod] <what to check> — how: `curl -s <prod url>/api/health` — pass: `{"ok":true}` and the new field is present.
```

- **where**: `local` (in the PR's worktree, before merge), `stage` (after the staging deploy,
  before the prod gate), `prod` (after the prod deploy, before the ticket closes). Use only the
  stages the repo's deploy style has; mark `prod` only for what only prod can prove.
- **how**: one concrete mechanism (a test path, a walkthrough with its URL, a query, a `curl`).
  Not "test it".
- **pass**: observable and binary.
- Every acceptance criterion gets at least one item. Two to six items is typical.

## 4. Create it

- **Linear**: `save_issue` in the configured team, assigned to the user, in the `ready` state
  if they are about to start it, else the backlog. Parent: the epic the discussion belongs to,
  if there is one, keeping that epic's title convention (e.g. `Step 2b — <summary>`). Then
  `save_comment` for the agent notes. Send real newlines.
- **GitHub Issues**: `gh issue create`, then `gh issue comment` for the agent notes.
- Title ≤ 70 characters; it names the outcome, not the process.

## 5. Hand off

Reply with the ticket URL and the description verbatim. Do not restate the agent notes. Offer
"ticket to PR" as the next step.
