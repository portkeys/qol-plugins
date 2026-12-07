---
name: setup
description: Write down the user's judgment as a rubric their shadow can apply: the checkpoints where they usually just say "approve", what they check at each, the times they said no, and how the shadow reaches them. Use when the user runs /shadow-me:setup, says "set up shadow me", or wants to add or change a checkpoint or the channel the shadow uses.
---

# Shadow Me setup

Interview the user once and write `~/.shadow-me/rubric.md` from the template at
`${CLAUDE_PLUGIN_ROOT}/templates/rubric.md`. Nothing in the rubric is specific to any company or
team; every value comes from the user.

## 1. Existing rubric?

If `~/.shadow-me/rubric.md` exists, show the `Settings` block and ask: keep it, change a few
things (which?), or start over. For "change", edit only what they name. Never drop their
*My notes* or rules on a "start over" without saying how many will be lost and getting a yes;
back the old file up to `rubric.<date>.md` either way.

## 2. Ask, in one message

Ask as a short numbered list; "skip" or "default" is fine for anything.

1. **Your checkpoints.** Where in your work do you keep being the gate, and mostly just say
   "approve"? Offer these as a starting menu and let them add their own:
   - `merge`: about to merge a PR
   - `deploy`: about to approve a deploy or a prod hold
   - `post_deploy`: deciding whether to keep a release or roll it back
   - `ticket_ambiguity`: a ticket can be read two ways that lead to different work
   - `review_reply`: about to dismiss a reviewer's (or a review bot's) comment
2. **What you check** at each one before saying yes (CI green, someone reviewed it, you tried
   it on staging, ...). This becomes that checkpoint's `evidence` list.
3. **One time you said no.** A real case where you stopped something at one of these points,
   and why. Each answer becomes a rule and a *My notes* bullet. Two or three is plenty.
4. **How your shadow reaches you** when it is not sure: chat only, iMessage, Telegram,
   Discord, Slack DM, push notification, or ntfy. For a channel, the target (self-chat id,
   member id, topic). Mention that a two-way channel (iMessage, Telegram, Discord, Slack) lets
   them answer from a phone; push and ntfy only tell them to come back to the terminal.
5. **Your name** as the shadow should use it in messages.

## 3. Check the channel

For a two-way channel, confirm the plugin or MCP server is installed (its tools are listed).
If not, name what to install (for example the iMessage, Telegram or Discord channel plugin, or
a Slack MCP server), fall back to `chat` for now, and say so. Send one test message:
`[shadow-me] Test. Reply "ok" here.` and confirm the reply arrives before saving the channel.

## 4. Write the rubric

1. `mkdir -p ~/.shadow-me/evidence`.
2. Fill the template: `{{owner}}`, `{{channel}}`, `{{target}}`, and `{{checkpoints}}` as one
   entry per checkpoint, **all in `shadow` mode**:
   ```yaml
     merge:
       mode: shadow
       when: "about to merge a PR"
       evidence: ["CI green on all required checks", "every review thread answered", "tried it locally"]
   ```
3. Turn each "time I said no" into the narrowest rule that would have caught it, under
   *Always BLOCK*, *When to ask me* or *Concerns* (ask which, if unclear), plus one
   *My notes* bullet: `- <date>, <item>: <what happened>. Rule: <rule>.`
4. Remove template rules the user disagrees with; keep the rest. Show the final Settings block
   and the rules you added, in chat.

## 5. Tell them how to start

Three lines:

- Your checkpoints start in **shadow** mode: keep deciding as usual; your shadow decides
  quietly next to you and shows its call after yours.
- Any workflow that reaches a checkpoint runs it through `shadow-me:checkpoint`. To try it now,
  say "shadow this merge" on an open PR.
- In a week, run `/shadow-me:review` to go through its calls one by one and teach it where it
  was wrong.
