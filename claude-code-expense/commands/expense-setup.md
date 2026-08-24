---
description: One-time interview that saves your personal Concur defaults (folder, entity, category, department) so /submit-claude-expense can fill reports without asking again.
---

# Expense Setup

Interview the user once, then write their answers to a config file that
`/submit-claude-expense` reads on every future run. Nothing in this command is
specific to any company, team, or person — every value comes from the user.

## Config file location

```
~/.claude-code-expense/config.json
```

This lives **outside the plugin directory** on purpose, so `/plugin marketplace
update qol-plugins` can never overwrite it.

## Step 1 — Check for an existing config

If `~/.claude-code-expense/config.json` already exists, read it, show the user
the current values in a compact table, and ask:

> You already have a config. Do you want to (a) keep it, (b) change a few
> fields, or (c) start over from scratch?

Honor the answer. For (b), only ask about the fields they name. For (a), stop
here.

## Step 2 — Ask the questions

Ask these in **one message** as a numbered list, not one at a time. Tell the
user they can answer with "default" or "skip" for anything they're unsure of,
and that they can re-run `/expense-setup` any time to change an answer.

Group them so it doesn't feel like a form:

**About the receipts**

1. **Receipts folder** — where do you save receipt PDFs?
   (default: `~/Documents/Reimbursement`)
2. **Vendor / product** — what are you expensing?
   (default: `Anthropic - Claude Code subscription`)
3. **Receipt filename prefix** — used to mark a receipt as already processed.
   (default: `Receipt-Claude`, producing `Receipt-Claude-April2026.pdf`)
4. **Report name template** — `{month}`, `{year}` and `{vendor}` are
   substituted. (default: `Claude Code for {month} {year}`)

**About your Concur tenant**

5. **Concur URL** (default: `https://www.concursolutions.com/`)
6. **Entity** — the legal entity Concur shows on Create Expense Report.
   Ask them to copy the exact string from the dropdown.
7. **Expense Type** (default: `Software`)
8. **Service Schedule** — leave blank if your tenant has no such field.
   (default: `Service (prepaid)`)
9. **Currency** (default: `US, Dollar (USD)`)

**About your team's coding fields**

10. **Category**, 11. **Brand**, 12. **Department**, 13. **Project ID**

For 10–13, explain the useful option: answer **"auto"** and the plugin will
accept whatever Concur auto-populates for their team, which is correct for most
people. Answering with an exact string pins the value and makes the plugin
correct it if Concur populates something else. Answering "blank" means leave the
field empty.

Do **not** guess any of these from the user's email domain, git config, or
anything else on their machine. If they don't know a value, record `"auto"`.

## Step 3 — Confirm

Echo back the full set of answers as a table and ask for a yes before writing.
Resolve `~` to the real home directory for the folder path.

## Step 4 — Write the config

Create the directory if needed, then write JSON in exactly this shape. Use the
literal string `"auto"` for any coding field the user left to Concur, and `""`
for any field they want blank.

```json
{
  "version": 1,
  "receipts_folder": "~/Documents/Reimbursement",
  "receipt_prefix": "Receipt-Claude",
  "vendor_description": "Anthropic - Claude Code subscription",
  "report_name_template": "Claude Code for {month} {year}",
  "concur_url": "https://www.concursolutions.com/",
  "entity": "",
  "expense_type": "Software",
  "service_schedule": "Service (prepaid)",
  "currency": "US, Dollar (USD)",
  "category": "auto",
  "brand": "auto",
  "department": "auto",
  "project_id": ""
}
```

Then `mkdir -p` the receipts folder if it doesn't exist.

## Step 5 — Report back

Short summary: where the config was written, where the receipts folder is, and
this line:

> Save a receipt PDF to that folder, then run `/submit-claude-expense`. The
> first run will open Chrome and ask you to sign into Concur once.

Also mention `/expense-setup` re-runs any time they change teams or their
Concur tenant changes.
