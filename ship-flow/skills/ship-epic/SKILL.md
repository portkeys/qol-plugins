---
name: ship-epic
description: Drive an epic (a parent ticket with sub-tickets, in Linear or GitHub Issues) from its current state to every sub-ticket done, in dependency order and in waves. Each wave implements its tickets in parallel with ticket-to-pr subagents in git worktrees, then one babysit-deployment loop takes the wave's PRs through review, merge and deploy. Use when the user says "ship the epic", "ship ABC-123" for a parent ticket, "work through the epic", or gives an epic URL with intent to implement it. The tracker is the state; the plan is re-derived on every wakeup. Designed to run under /loop.
---

# Ship Epic

A thin orchestrator. It plans, dispatches, waits and summarizes. Every judgment call (an
ambiguous ticket, a merge, a deploy, keep or roll back) goes through the gates in
`ticket-to-pr` and `babysit-deployment`. Nothing here merges, approves or decides on its own.

Read `~/.ship-flow/config.md` first (`tracker`, `branch`, `wave_cap`, `worker_preamble`). No
config → ask the user to run `/ship-flow:setup`.

**The tracker is the state, not the conversation.** Every wakeup re-reads the epic and derives
what is done, what is unblocked and what is in flight from the tracker plus `gh pr list`. A
compaction, a restart or a `/clear` loses nothing. Never keep the plan only in context.

If not already in a /loop, start one immediately (self-paced, task
`/ship-flow:ship-epic <EPIC-ID>`).

## 1. Plan (every wakeup)

1. Read the epic and its sub-tickets, with each one's state, title, description and
   **Agent notes** comment.
   - Linear: `get_issue <EPIC>` and `list_issues` with `parentId` (include archived).
   - GitHub: the parent issue's sub-issues, or the task list in its body
     (`gh issue view <n> --json body,title`, then each `#<n>` it lists).
2. Build the dependency graph from three sources, any of which can block:
   - tracker relations (`blockedBy`, "blocked by #<n>");
   - description text: "blocked on <X>", "prerequisite for", "once <X> lands";
   - **title convention**: `Step 1a` and `Step 1b` run in parallel; `Step 1` and `Step 2` run
     in sequence; a step depends on every step with a smaller number. No step numbers → the
     first two sources only.
3. Classify each sub-ticket:

   | class | means |
   |---|---|
   | `done` | in the `done` state, or cancelled |
   | `in_flight` | `started` or `in_review`, or an open PR exists for its branch |
   | `ready` | every dependency `done`, and not started |
   | `blocked` | a dependency is not `done` |
   | `deferred` | the description names an outside blocker that still holds |
   | `escalated` | its subagent stopped at a gate that is waiting on the user |

4. Print the plan as a table (id, title, class, depends on, PR) **before acting**, once per
   change of state.

## 2. Dispatch a wave

- A wave is the `ready` set, capped at `wave_cap` (an argument overrides it). More `ready`
  than the cap → take them in step order, then creation order.
- For each ticket, spawn a fresh subagent (Agent tool, general-purpose):

  > `<worker_preamble>` Run the `ship-flow:ticket-to-pr` skill for `<id>` in a git worktree at
  > `.claude/worktrees/<id-lowercase>` of `<repo path>`. Move the ticket to the ready state
  > first if it is in the backlog. Stop after the PR is open and report the PR URL, or the
  > question you stopped on.

  Subagents run in parallel, each in its own worktree, so they never touch each other's files.
  Tickets in one wave that change the same lock file will conflict at merge time; the rebase
  step in `babysit-deployment` handles that, not this skill.
- Collect the PR numbers. A subagent that stopped at the `ticket_ambiguity` gate is
  `escalated`; the wave continues without it.
- A `stop` from the user on any ticket freezes the whole epic: no new waves, and nothing
  further on in-flight PRs, until they say `approve` or `block`.

## 3. Watch the wave

Run **one** `babysit-deployment` loop over the wave's PRs
(`/ship-flow:babysit-deployment <pr1> <pr2> ...`). It owns the review handling, the merge,
deploy and post-deploy gates, the ticket's move to `done` and its summary comment.

This skill's own wakeup while a wave is in flight: about 1200 s. Each wakeup, re-run step 1; a
ticket that became `done` may unblock the next wave.

## 4. Next wave

When every ticket in the wave is `done`, `deferred` or `escalated`, go to step 2 with the new
`ready` set. Dependents of an `escalated` ticket stay `blocked` until it is `done`.

## 5. Finish

Every sub-ticket `done` or `deferred` → post a summary comment on the epic (per ticket: PR,
deploy time, verification outcome; deferred tickets with their blocker). Move the epic to
`done` only if nothing is deferred; otherwise leave it open and say which tickets remain and
why. END the loop.

## Large epics

A 20–30 ticket epic is several hours of waves. Keep this skill's context small: never read PR
diffs or CI logs here, carry only the plan table, and let the loop compact. If a wave's babysit
loop is still running when a wakeup arrives, do not start a second one for the same PRs.

## Guardrails

- Never implement a ticket in this context; always a subagent in a worktree.
- Never start a `blocked` ticket early, even when its blocker's PR is merged but not yet
  `done`.
- Never bypass a gate; this skill has no merge, approve or deploy commands of its own.
- End every turn with a terminal state or a scheduled wakeup.
