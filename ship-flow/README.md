# ship-flow

An engineering flow for coding agents, from a discussion to a change verified in production.
Each step is a skill you can use on its own; together they ship a whole epic while you do
something else. One setup makes it yours.

> Part of `qol-plugins`, a small collection of quality-of-life Claude Code plugins.

## Why you might want this

A coding agent can write the code for a ticket in minutes. Then it stops, and the rest is you:
opening the PR, waiting for the review bot, answering its comments, rebasing, waiting for CI,
merging, watching the deploy, clicking the prod approval, checking prod still works, closing
the ticket. For an epic with ten tickets that depend on each other, that waiting and clicking
*is* your day.

ship-flow hands that part to the agent too, without handing over your judgment:

- **It keeps going.** Each step runs as a loop that checks back on its own: when the review
  lands, when CI finishes, when the deploy reaches the approval step. You are not the one
  refreshing GitHub.
- **It stops where you would.** An ambiguous ticket, the merge, the prod deploy, keep or roll
  back: at each of these it gathers the evidence and asks you, in chat or on your phone. Or,
  with [shadow-me](../shadow-me/README.md), a read-only shadow learns your answers and takes
  over the gates you trust it with, one at a time.
- **It ships epics, not just tickets.** Point it at a parent ticket. It works out the
  dependency order, implements a few tickets in parallel (each in its own git worktree), takes
  them to prod, and starts the next wave when their blockers are done. The tracker is the
  state, so a restart loses nothing.
- **It fits your setup.** Linear or GitHub Issues; your branch and PR naming; a repo where
  merged means done, one that deploys on merge, or one with a manual prod gate. The odd parts
  of your pipeline go in a notes file the skills read and obey.

**Good fit:** you already use Claude Code to write code, you work from tickets, and you spend
real time shepherding PRs to production. **Not for you (yet):** you have no tracker, or your
team needs a human to write every line.

### A day with it

You finish a design discussion with the agent and say *"create tickets for this"*. Five tickets
appear in Linear, each with a short description for people and a verification plan for the
agent. You say *"ship the epic ABC-100"* and go to a meeting. The agent opens three PRs, fixes
what the review bot found, merges them, and watches the deploy. Your phone buzzes once: a
migration in ticket 2 rewrites data, do you approve? You reply `block`. By the afternoon four
tickets are verified in prod, ticket 2 has a fix PR waiting for you, and the epic has a summary
comment saying exactly that.

```
discussion ──▶ ticket ──▶ PR ──▶ review ──▶ merge ──▶ deploy ──▶ verified in prod
   discussion-to-ticket   ticket-to-pr   └────────── babysit-deployment ──────────┘
                                          review-pr-comments
              └───────────────────────── ship-epic (many tickets, in waves) ─────────────────┘
```

## Skills

- [setup](skills/setup/SKILL.md) — The customization step: tracker, conventions, deploy style, gates.
- [discussion-to-ticket](skills/discussion-to-ticket/SKILL.md) — A short ticket for people, agent notes and a verification plan for the agent.
- [ticket-to-pr](skills/ticket-to-pr/SKILL.md) — Implement one ticket and open a PR in your conventions.
- [review-pr-comments](skills/review-pr-comments/SKILL.md) — Accept or reject each review comment, fix, push and reply.
- [babysit-deployment](skills/babysit-deployment/SKILL.md) — Watch a PR through review, merge and deploy; stop at every gate.
- [ship-epic](skills/ship-epic/SKILL.md) — Plan an epic by its dependencies and ship it wave by wave.

## Install

```
/plugin marketplace add portkeys/qol-plugins
/plugin install ship-flow@qol-plugins
/ship-flow:setup
```

Needs the `gh` CLI, signed in. For Linear, the Linear MCP server. `ship-epic` and
`babysit-deployment` run under `/loop`.

## Use

| say | what happens |
|---|---|
| "create a ticket for this" | the discussion becomes a ticket with a verification plan |
| "implement ABC-123" | branch, code, PR |
| "ship ABC-123" | the same, then review, merge and deploy, stopping at each gate |
| "ship the epic ABC-100" | every sub-ticket, in dependency order, a few in parallel |

## Make it yours

Everything personal lives in `~/.ship-flow/config.md`, outside the plugin, so updates never
overwrite it. `/ship-flow:setup` writes it; you can edit it by hand.

- **Ticket system**: Linear or GitHub Issues, with your state names.
- **Conventions**: branch pattern, PR title pattern, merge style, review bot.
- **Deploy style, per repo**: `merge-only`, `on-merge` (the host deploys the default branch),
  or `gated` (CI waits at a manual approval before prod).
- **Pipeline notes**: the commands and rules only your pipeline has (how to approve the prod
  hold, how to roll back, a smoke check). In the config, or a private file it points to. Where
  your notes differ from a skill, your notes win.
- **Wave size**: how many tickets an epic works on at once.

## The gates, and shadow-me

The flow stops at the moments you used to decide: an ambiguous ticket, the merge, the prod
deploy, keep or roll back. With `checkpoints: ask` it asks you in chat. With
[shadow-me](../shadow-me/README.md) installed and `checkpoints: shadow-me`, each gate runs
through your shadow: it decides next to you while it learns, and for you once you hand a gate
over. The gate names the flow uses are `ticket_ambiguity`, `merge`, `deploy` and `post_deploy`.

## Layout

```
ship-flow/
├── .claude-plugin/plugin.json
├── skills/setup/SKILL.md                  # /ship-flow:setup
├── skills/discussion-to-ticket/SKILL.md
├── skills/ticket-to-pr/SKILL.md
├── skills/review-pr-comments/SKILL.md
├── skills/babysit-deployment/SKILL.md
├── skills/ship-epic/SKILL.md
└── templates/config.md
```
