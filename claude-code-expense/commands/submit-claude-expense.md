---
description: Read the most recent receipt PDF from your receipts folder and create a Concur expense report (stops before Submit for manual approval).
---

# Submit Expense

You are filling out a Concur expense report for the user's recurring
subscription receipt. The user has already saved the receipt PDF to a folder on
disk — your job is to read it, extract three values, drive Concur in a browser
to fill out the form, attach the PDF, and then STOP without submitting.

You do NOT have Gmail access. You do NOT need Gmail access. The PDF is already
on disk.

**Every company-, team-, and person-specific value in this workflow comes from
the user's config file. Never hard-code or guess one.**

## Step 0 — Load the user's config

Read `~/.claude-code-expense/config.json`.

**If it does not exist**: this is a first run. Tell the user:

> Looks like this is your first run — let me get your defaults set up first.

Then execute the `/expense-setup` command's interview inline (read
`${CLAUDE_PLUGIN_ROOT}/commands/expense-setup.md` and follow it), write the
config, and continue from Step 1 in the same run. Do not make the user re-invoke
this command.

**If it exists**: load it and refer to its keys throughout. Below, `{key}` means
the value of that key from the config.

## Step 1 — Find the receipt PDF

The receipts folder is `{receipts_folder}` (expand `~`).

Use `ls -lt` to list `.pdf` files in that folder by modification time, newest
first. Classify each PDF:

- **"Processed"** — filenames matching `{receipt_prefix}-<MonthName><Year>.pdf`
  (e.g. `Receipt-Claude-April2026.pdf`). Already handled by a prior run; ignore.
- **"Unprocessed"** — any other PDF filename.

Pick the **most recently modified unprocessed PDF**.

**Edge cases:**

- **Zero PDFs**: tell the user "No PDF found in `{receipts_folder}`. Please save
  the receipt there and re-run `/submit-claude-expense`." Then STOP.
- **Zero unprocessed, some processed**: list the processed filenames and ask
  whether to force re-processing one. STOP and wait.
- **Multiple unprocessed**: pick the most recent, but say which one you picked
  and list the ones you're ignoring.

## Step 2 — Extract data from the PDF

Use the `pdf` skill to extract three fields:

- **Amount** — the total charged, as a plain number (`$20.00` → `20.00`)
- **Service Start Date** — start of the billing/service period, `MM/DD/YYYY`
- **Service End Date** — end of the same period, `MM/DD/YYYY`
  (line item `Jul 4–Aug 4, 2026` → start `07/04/2026`, end `08/04/2026`)

The **Transaction Date** for Concur is the SAME value as Service Start Date.

If you cannot confidently find all three, STOP and report exactly what you see
in the PDF. Do not proceed to Concur with guessed values.

Also compute **month name** (e.g. `April`) and **4-digit year** from the Service
Start Date.

## Step 3 — Rename the PDF to the canonical filename

Canonical filename: `{receipt_prefix}-<MonthName><Year>.pdf`

If already named that, skip. Otherwise check whether that name already exists:

- **Exists**: STOP. Tell the user: "A receipt for <Month> <Year> was already
  processed (`<filename>` exists). A Concur report for this month was likely
  already created. To re-process, delete or rename the existing file first."
  Create nothing in Concur.
- **Does not exist**: `mv` the file and report the rename.

Record the absolute path for Step 7.

## Step 4 — Open Concur via the plugin's Playwright MCP

Use this plugin's bundled Playwright server — the
`mcp__plugin_claude-code-expense_concur-chrome__*` tools, NOT the generic
`mcp__playwright__*` server. Only the plugin's server drives real Chrome with
the persistent user data directory holding the Concur login session:

```
~/Library/Application Support/claude-code-playwright-profile
```

Navigate to `{concur_url}` (follow any redirect to a tenant-specific URL).

**If you land on a login page**: the session expired. Do NOT attempt to sign in
yourself. STOP and tell the user: "Concur session expired — please sign into
Concur in the Chrome window that just opened, then re-run
`/submit-claude-expense`." Leave the window open.

Once signed in, navigate to **Expense → Manage Expenses → Create New Report**
(or the current UI equivalent).

## Step 5 — Fill the "Create Expense Report" form

| Field | Value |
|---|---|
| Report Name | `{report_name_template}` with `{month}`, `{year}`, `{vendor}` substituted (e.g. `Claude Code for April 2026`) |
| Report Date | Leave as default (today) |
| Business Purpose | Leave blank |
| Entity | `{entity}` — if config has `""`, leave whatever Concur pre-selects |
| Comment | Leave blank |

Click **Create Report**.

## Step 6 — Add the expense line item

Click **Add Expense** → **Manually Create Expense** (or "Create New Expense").

| Field | Value |
|---|---|
| Expense Type | `{expense_type}` |
| Transaction Date | Service Start Date from the PDF |
| Business Purpose or Comments | Leave blank |
| Vendor Description | `{vendor_description}` |
| Amount | Amount from the PDF (number only) |
| Currency | `{currency}` |
| Category | `{category}` |
| Brand | `{brand}` |
| Department | `{department}` |
| Project ID | `{project_id}` |
| Service Schedule | `{service_schedule}` |
| Service Start Date | Same as Transaction Date |
| Service End Date | Service End Date from the PDF |

**Reading the coding fields (Category / Brand / Department / Project ID):**

- Value is `"auto"` → accept whatever Concur auto-populates. If Concur leaves it
  **empty and the field is required**, STOP and ask the user what to set it to,
  then offer to save that answer into their config so future runs don't ask.
- Value is `""` → leave the field blank.
- Value is an exact string → set the field to that string. If Concur
  auto-populated something different, correct it to the config value and
  mention the difference in your summary.

Never guess a coding value from the user's email domain, company name, or
anything else. Ask.

## Step 7 — Attach the PDF receipt

Use the Playwright MCP's file upload capability to attach the PDF as the receipt
for this line item ("Attach Receipt" / "Upload Receipt"). Use the absolute path
recorded in Step 3.

Then click **Save Expense**. Saving the line item does NOT submit the report —
it stays in "Not Submitted" state.

## Step 8 — STOP. Do not submit.

**CRITICAL REQUIREMENT**: Do NOT click "Submit Report". Do NOT click any button
labeled "Submit". Leave the report in "Not Submitted" state so the user reviews
and submits manually. This is explicit and non-negotiable.

## Step 9 — Report back

A few lines only:

- Which PDF you processed (filename, and whether you renamed it)
- Amount, Service Start Date, Service End Date extracted
- Full path to the saved PDF
- Concur report name and report number (if visible)
- Any field where Concur's auto-populated value differed from the config
- "Please review in Concur and click **Submit Report** when ready."

Don't restate the workflow.

## Failure handling

- **Canonical filename already exists**: STOP (Step 3).
- **No PDF found**: STOP (Step 1).
- **PDF parsing fails or is ambiguous**: STOP. Create nothing in Concur. Report
  exactly what you extracted and ask the user to fill the form manually.
- **Concur SSO expired**: STOP (Step 4). Leave the browser open.
- **Concur UI has changed** (button missing, unexpected modal, field gone): STOP
  at the last step you completed successfully. Report what worked and what
  broke. Do NOT force through or guess.
- **Required field not covered by the config**: STOP and ask, then offer to
  persist the answer to `~/.claude-code-expense/config.json`.
- **Never retry automatically within a single run.** Fail clean.

## Notes

- All defaults live in `~/.claude-code-expense/config.json`. Run
  `/expense-setup` to change them.
- Anthropic receipts typically arrive on the 4th of each month from
  `invoice+statements@mail.anthropic.com` with subject `Your receipt from
  Anthropic, PBC #XXXX-XXXX-XXXX`. The user saves the PDF attachment to the
  receipts folder before running this command.
