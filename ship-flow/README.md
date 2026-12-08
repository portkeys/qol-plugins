# ship-flow

An engineering flow for coding agents, from a discussion to a change verified in production.
Each step is a skill you can use on its own; together they ship a whole epic while you do
something else. One setup makes it yours.

> Part of `qol-plugins`, a small collection of quality-of-life Claude Code plugins.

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
