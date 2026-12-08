---
name: setup
description: Make ship-flow yours. A short interview writes ~/.ship-flow/config.md: your ticket system (Linear or GitHub Issues), branch and PR conventions, review bot, how each repo deploys, and whether the approve moments go through shadow-me. Use when the user runs /ship-flow:setup, says "set up ship flow", or wants to change the tracker, conventions or a repo's deploy style.
---

# ship-flow setup

Interview the user once and write `~/.ship-flow/config.md` from the template at
`${CLAUDE_PLUGIN_ROOT}/templates/config.md`. Nothing in the config is specific to any company or
team; every value comes from the user or from what you can read on their machine.

## 1. Existing config?

If `~/.ship-flow/config.md` exists, show its Settings block and ask: keep it, change a few
things (which?), or start over. For "change", edit only what they name. Back the old file up to
`config.<date>.md` before a "start over". Never touch the *Pipeline notes* section unless asked.

## 2. Read what you can first

Do not ask for what the machine already says:

- Name: `owner` in `~/.shadow-me/rubric.md` if it exists, else `git config user.name`.
- GitHub login: `gh api user -q .login` (for `{user}` in the branch pattern).
- In a git repo: the default branch, recent branch names and PR titles
  (`gh pr list --state merged --limit 10 --json title,headRefName`) suggest the conventions;
  `.circleci/`, `.github/workflows/`, `vercel.json`, `netlify.toml` suggest the deploy style.
- shadow-me: installed if the `shadow-me:checkpoint` skill is listed and
  `~/.shadow-me/rubric.md` exists.

## 3. Ask, in one message

A short numbered list, each with the default you found. "default" or "skip" is fine.

1. **Your name**, as the skills should use it.
2. **Ticket system**: Linear or GitHub Issues.
   - Linear: confirm the Linear MCP server is connected (its tools are listed). If not, say how
     to add it and stop here; the flow cannot read tickets without it. Then ask the team name
     and the four state names (defaults: Todo, In Progress, In Review, Done).
   - GitHub Issues: states are open / closed; `ready` is a label if they use one, else any open
     issue.
3. **Branch and PR title patterns** (defaults: `{user}/{id}` and `{ID}: {summary}`), and the
   merge style (squash, merge or rebase).
4. **Review bot**: Copilot, another bot's login, or none.
5. **How this repo deploys** (and any other repo they name):
   - `merge-only`: merged is finished;
   - `on-merge`: the host deploys the default branch by itself;
   - `gated`: CI deploys to staging and waits at a manual approval before prod.
   For `on-merge` and `gated`, ask for a **prod check**: one command or URL that proves which
   commit prod serves (a `/version` endpoint, an image tag query). Empty is allowed. For
   `gated`, ask for the name of the approval job and how they approve it today; write the
   answer under *Pipeline notes*.
6. **Wave size** for epics: how many tickets to implement in parallel (default 3).
7. **The approve moments** (merge, deploy, keep or roll back, an ambiguous ticket):
   - shadow-me installed → default `shadow-me`: each gate runs through `shadow-me:checkpoint`,
     in whatever mode their rubric gives it.
   - not installed → `ask`, and mention in one line that
     `/plugin install shadow-me@qol-plugins` lets a read-only shadow learn these calls.

## 4. Write the config

1. `mkdir -p ~/.ship-flow`.
2. Fill the template. The repo they are in goes under `repos:` by `owner/name` only when it
   differs from `default`.
3. With `checkpoints: shadow-me`, check that the rubric's `checkpoints:` block has the four
   names this flow uses: `ticket_ambiguity`, `merge`, `deploy`, `post_deploy`. For each one
   missing, say so and offer `/shadow-me:setup` to add it; until then that gate asks in chat.
4. Show the final Settings block in chat.

## 5. Tell them how to start

- One ticket: "ship `<ticket id>`" (implements it, opens the PR, watches it to prod).
- A whole epic: "ship the epic `<id>`".
- Turn a discussion into a ticket first: "create a ticket for this".
- Everything personal lives in `~/.ship-flow/config.md`; plugin updates never overwrite it.
