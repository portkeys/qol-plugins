---
name: ticket-to-pr
description: Implement a ticket (a Linear ticket like ABC-123 or a GitHub issue like #50) and open a pull request that follows the conventions in ~/.ship-flow/config.md: branch name, PR title and body, verification plan, review bot. Use when the user says "implement ABC-123", "implement #50", "create a PR for this ticket", "turn this ticket into a PR", "start on the ticket", or names a ticket with intent to build it.
---

# Ticket → PR

Turn a ticket into an open pull request, ready for review.

Read `~/.ship-flow/config.md` first: `tracker`, `branch`, `pr_title`, `review_bot`,
`checkpoints`. No config → ask the user to run `/ship-flow:setup`; for this one run, infer the
conventions from recent merged PRs and say what you assumed.

| | Linear | GitHub Issues |
|---|---|---|
| Read it | Linear MCP `get_issue` + `list_comments` | `gh issue view <n> --comments` |
| PR body first line | the ticket URL | `Fixes #<n>` (closes it on merge) |
| After the PR opens | link the PR, move the ticket to `in_review` | nothing |

## 1. Read the ticket

Read the description and every comment. Look for a comment titled **Agent notes** (tickets made
by `discussion-to-ticket` keep implementation detail and the **Verification plan** there). Read
any ticket it names as a prerequisite. Keep the Verification plan; step 4 copies it into the PR.

**Ambiguity is a gate** (`ticket_ambiguity`). If the ticket, its notes and the codebase together
do not settle a choice that changes the implementation:

- `checkpoints: shadow-me` → run the `shadow-me:checkpoint` skill for `ticket_ambiguity`, with
  the description, the notes, the candidate readings and the codebase facts that favour one.
  Code the reading it approves and state it in the PR body under **Why**.
- `checkpoints: ask` → ask the user and wait, before coding.

A ticket with no Verification plan is not ambiguous; draft one in step 4.

## 2. Branch

Always from a fresh default branch; a stale base makes a noisy PR:

```bash
git fetch origin && git checkout <default> && git merge --ff-only origin/<default>
git checkout -b <branch from the config pattern>
```

Use a git worktree instead when told to, or when another session is working in this checkout:
`git worktree add <path> -b <branch> origin/<default>`.

Move the ticket to `started`.

## 3. Implement and commit

Follow the ticket's scope; do not add what it did not ask for. Follow the repo's own
instructions (`CLAUDE.md`, contributing guide) for style, tests and lint, and run them before
committing. Commits: short imperative subject, a few bullets at most.

## 4. Open the PR

```bash
git push -u origin HEAD
gh pr create --title "<pr_title pattern filled in>" --body "..."
```

PR body:

- First line: the ticket link (see the table above).
- **What**: bullets of the change.
- **Why**: one or two bullets tying back to the ticket, plus any reading chosen in step 1.
- **Testing**: how it was verified.
- **Verification**: the ticket's Verification plan copied verbatim (`[local]` / `[stage]` /
  `[prod]` items with how and pass condition). No plan in the ticket → draft the items from the
  acceptance criteria and the diff in the same format, head the section
  `Verification (drafted — not in ticket)`, and post the same plan as a comment on the ticket.
  A low-risk change (copy, styling, docs, tests only, a small covered refactor) may say
  `Verification: none beyond CI — <one-line reason>`.

One PR per ticket. A PR that depends on another open PR is opened stacked
(`--base <other-branch>`) and says so; after the base merges, rebase it onto the default branch
(`git rebase --onto origin/<default> origin/<old-base> <branch>`), force-push with lease and
`gh pr edit --base <default>`.

## 5. Review bot

`review_bot: none` → skip, and say so in the hand-off.

`copilot`: repositories are often set to request it automatically, and that does not always
fire. Check over REST (the GraphQL `reviewRequests` field hides bot reviewers), and request it
if missing:

```bash
gh api repos/{owner}/{repo}/pulls/<n>/requested_reviewers --jq '[.users[].login]'
gh api -X POST repos/{owner}/{repo}/pulls/<n>/requested_reviewers \
  -f 'reviewers[]=copilot-pull-request-reviewer[bot]'
```

Another bot: request it the way the repo's instructions say.

## 6. Hand off

End with a summary that **always includes the PR URL**. Opening the PR is where this skill
ends; do not start a watch loop yourself. Offer `babysit-deployment` to handle the review, the
merge gate and the deploy. Several PRs opened → one babysit loop for the whole set.
