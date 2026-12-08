# qol-plugins

Small quality-of-life plugins for [Claude Code](https://docs.claude.com/en/docs/claude-code).
Each one takes a chore I kept doing by hand and hands it to the agent, with a human
checkpoint where it matters.

## Plugins

| Plugin | What it does |
|---|---|
| [**shadow-me**](shadow-me/README.md) | Teach a coding agent your judgment at the moments you usually just say "approve". A read-only shadow decides next to you, you review where it agreed, and you hand over checkpoints one at a time. It asks you, by chat or phone, when it is not sure. |
| [**ship-flow**](ship-flow/README.md) | My engineering flow as skills: discussion to ticket, ticket to PR, review comments, merge and deploy watching, whole epics in waves. One setup points it at Linear or GitHub Issues and your own pipeline. Uses shadow-me at the approve moments. |
| [**claude-code-expense**](claude-code-expense/README.md) | Fill out a Concur expense report from a monthly subscription receipt PDF. Stops before Submit so you review and click it yourself. |

## Install

Add the marketplace once, then install only the plugins you want:

```
/plugin marketplace add portkeys/qol-plugins
/plugin install shadow-me@qol-plugins
/plugin install ship-flow@qol-plugins
/plugin install claude-code-expense@qol-plugins
```

Update later with `/plugin marketplace update qol-plugins`. Your settings live outside the
plugin folders (`~/.shadow-me/`, `~/.ship-flow/`, `~/.claude-code-expense/`), so updates never overwrite them.

## Start here

- **shadow-me**: run `/shadow-me:setup`, keep working as usual for a week with every checkpoint
  in shadow mode, then run `/shadow-me:review`.
- **ship-flow**: run `/ship-flow:setup`, then say "ship `<ticket>`" or "ship the epic `<id>`".
- **claude-code-expense**: run `/expense-setup` once, then `/submit-claude-expense` each month.

## Layout

```
qol-plugins/
├── .claude-plugin/marketplace.json   # the plugin list
├── shadow-me/                        # agent + skills + read-only hook
├── ship-flow/                        # six skills + config template
└── claude-code-expense/              # slash commands + Playwright MCP
```

## Contributing

Issues and PRs welcome. Most plugins here are plain markdown (skills, commands, agents), so
most fixes are small text edits. After a merge, everyone picks them up with
`/plugin marketplace update qol-plugins`.
