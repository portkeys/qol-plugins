# claude-code-expense

A Claude Code plugin that fills out a **Concur** expense report for a recurring
subscription receipt — Claude Code, or anything else you expense monthly.

> Part of [`qol-plugins`](../README.md), a small collection of quality-of-life
> Claude Code plugins.

You save the receipt PDF to a folder. You run one slash command. Claude drives
Concur in a browser, fills out every form field, attaches the PDF, and stops
just before Submit so you review and click **Submit Report** yourself.

No Gmail access. No OAuth. No scheduling. No corporate-IT friction.

**Nothing is hard-coded to any company or team.** On first run the plugin
interviews you once, saves your answers to
`~/.claude-code-expense/config.json`, and reuses them every month after that.

## Prerequisites

- macOS
- [Claude Code](https://docs.claude.com/en/docs/claude-code) installed (`claude` in `$PATH`)
- Node.js 18+ (for `npx` to launch the Playwright MCP server)
- An SAP Concur account you can sign into in a browser

## Install

At the Claude Code prompt, from any directory:

```
/plugin marketplace add portkeys/qol-plugins
/plugin install claude-code-expense@qol-plugins
```

No restart needed. If the slash commands don't appear, run `/reload-plugins`.

## Set up (once)

```
/expense-setup
```

Claude asks you a short list of questions and writes your answers to
`~/.claude-code-expense/config.json`:

| What it asks | Example | Notes |
|---|---|---|
| Receipts folder | `~/Documents/Reimbursement` | Created for you if missing |
| Vendor / product | `Anthropic - Claude Code subscription` | Goes in Vendor Description |
| Receipt filename prefix | `Receipt-Claude` | Marks a receipt as processed |
| Report name template | `Claude Code for {month} {year}` | `{month}` `{year}` `{vendor}` |
| Concur URL | `https://www.concursolutions.com/` | Your tenant if different |
| Entity | *copy from your Concur dropdown* | |
| Expense Type | `Software` | |
| Service Schedule | `Service (prepaid)` | Blank if your tenant lacks it |
| Currency | `US, Dollar (USD)` | |
| Category / Brand / Department / Project ID | `auto` | See below |

**The coding fields.** Category, Brand, Department and Project ID differ per
team and are the usual reason a shared expense automation breaks. Three answers
are accepted:

- **`auto`** (recommended) — accept whatever Concur auto-populates for your
  team. Correct for most people. If Concur leaves a required field empty, the
  plugin stops and asks rather than guessing, then offers to save your answer.
- **an exact string** — pin the value, and correct Concur if it populates
  something else.
- **blank** — leave the field empty.

The config lives **outside** the plugin directory, so
`/plugin marketplace update qol-plugins` never overwrites it. Re-run
`/expense-setup` any time to change an answer — it will offer to edit just the
fields you name.

## First run

Save any receipt PDF to your receipts folder, then:

```
/submit-claude-expense
```

The plugin uses a **separate** Chrome profile at
`~/Library/Application Support/claude-code-playwright-profile`, so it never
touches your everyday browser. On the first run Chrome opens on the Concur login
page — **complete SSO / 2FA manually**. Cookies persist, so future runs go
straight through. When the session eventually expires (typically 30–90 days),
the run pauses and asks you to sign in again.

If you skip `/expense-setup`, the first `/submit-claude-expense` runs the
interview for you and then continues in the same session.

## Monthly workflow

1. Receipt email arrives (for Claude Code: the 4th of each month, from
   `invoice+statements@mail.anthropic.com`)
2. Save the PDF attachment to your receipts folder — any filename is fine
3. `claude` → `/submit-claude-expense`
4. Review the draft report in Concur and click **Submit Report**

Roughly 30 seconds a month.

## What it does, step by step

1. Finds the most recent **unprocessed** PDF in your receipts folder
2. Extracts **Amount**, **Service Start Date**, **Service End Date** via the pdf skill
3. Renames the file to `<prefix>-<Month><Year>.pdf` — this is the idempotency guard
4. Opens Concur in the Playwright-controlled Chrome profile
5. Creates the report using your report-name template and Entity
6. Adds one expense line item from your config plus the values from the PDF
7. Attaches the PDF as the receipt and saves the line item
8. **Stops before Submit** — always, non-negotiable

## File layout

```
qol-plugins/                                  # marketplace root
├── .claude-plugin/marketplace.json
├── claude-code-expense/
│   ├── README.md                             # this file
│   ├── .claude-plugin/plugin.json
│   ├── .mcp.json                             # Playwright MCP server
│   └── commands/
│       ├── expense-setup.md                  # /expense-setup
│       └── submit-claude-expense.md          # /submit-claude-expense
├── shadow-me/                                # another plugin
└── README.md                                 # the collection
```

Both commands are plain markdown. Edit them freely and run `/reload-plugins`.

## Troubleshooting

**Slash commands don't show up** — `/reload-plugins`. Then check `/plugin` lists
`claude-code-expense` as enabled.

**Marketplace add failed** — confirm you can reach GitHub
(`git ls-remote https://github.com/portkeys/qol-plugins`). Behind a proxy, clone
manually and add the local path:
```bash
git clone https://github.com/portkeys/qol-plugins ~/claude-plugins/qol-plugins
```
then `/plugin marketplace add ~/claude-plugins/qol-plugins`.

**"No PDF found"** — save the receipt to the folder shown in your config.

**"A receipt for <Month> <Year> was already processed"** — the idempotency guard.
A file named `<prefix>-<Month><Year>.pdf` exists, so that month's report was
probably already created. Delete or rename it to force a re-run.

**"Concur session expired"** — sign in inside the Chrome window that opened,
then re-run.

**Wrong Category / Brand / Department** — run `/expense-setup`, choose "change a
few fields", and pin the exact strings from your Concur dropdowns.

**Concur UI changed** — edit Step 5/6 of
`claude-code-expense/commands/submit-claude-expense.md` to match, then
`/reload-plugins`. A PR is welcome so everyone gets the fix.

**A run created a partial report and crashed** — Concur has no rollback. Delete
the half-created report in Concur. If the PDF was already renamed to the
canonical form, rename it back before re-running.

## Uninstall

```
/plugin uninstall claude-code-expense@qol-plugins
/plugin marketplace remove qol-plugins
```

Your receipts, your config at `~/.claude-code-expense/`, and the Playwright
profile are left in place — delete those manually for a full cleanup.

## Contributing

Issues and PRs welcome at
[portkeys/qol-plugins](https://github.com/portkeys/qol-plugins). Both commands
are markdown files; most fixes are small text edits. After a merge, everyone
picks it up with `/plugin marketplace update qol-plugins`.
