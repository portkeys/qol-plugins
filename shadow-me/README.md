# shadow-me

Teach a coding agent your judgment at the moments you usually just say "approve": merging a PR,
approving a deploy, keeping a release. A fresh, read-only **gatekeeper** shadows your decisions,
you review where it agreed with you and where it didn't, and the rules it learns let you hand
over one checkpoint at a time.

> Part of `qol-plugins`, a small collection of quality-of-life Claude Code plugins.

## Skills

- [setup](skills/setup/SKILL.md) — Write down your judgment: checkpoints, what you check, the times you said no, how to reach you.
- [checkpoint](skills/checkpoint/SKILL.md) — Let a read-only shadow decide at a checkpoint the way you would, and ask you when it is not sure.
- [review](skills/review/SKILL.md) — Go through your shadow's calls one by one and turn disagreements into rules.
- [gatekeeper](agents/gatekeeper.md) (agent) — The shadow itself: fresh context, read-only, strict JSON verdict.

## Why

Coding agents write code fast. Then you become the bottleneck: reading the PR, waiting for CI,
answering review bots, clicking the deploy button. Most of the time you just say "approve". The
other times are where your judgment lives, and that is what this plugin writes down.

## How it works

1. **Setup** (`/shadow-me:setup`): a short interview creates `~/.shadow-me/rubric.md`: your
   checkpoints, what you check at each one, a few times you said no, and how your shadow can
   reach you (chat, iMessage, Telegram, Discord, Slack, push, ntfy).
2. **Shadow mode** (the first week or two): at each checkpoint you decide as usual. The
   gatekeeper decides too, blind to your answer, and shows its call after yours. Both go in
   `~/.shadow-me/decisions.jsonl`.
3. **Review** (`/shadow-me:review`, weekly): walk through its calls one by one, mark agree or
   disagree, and say why. Disagreements become rules and precedents in your rubric. Only what
   you agree to is written.
4. **Auto mode**, one checkpoint at a time: when a checkpoint has enough reviewed decisions
   with high agreement, the review suggests moving it to `auto`. Then the gatekeeper's APPROVE
   acts, BLOCK fixes forward, and ESCALATE **reaches you and waits**. When it is not sure, it
   asks; it never acts on a timeout.

The gatekeeper is read-only: a plugin hook refuses any write, merge, push, deploy or POST it
tries, and it returns a strict JSON verdict (`APPROVE` / `BLOCK` / `ESCALATE`, confidence,
evidence checked, concerns).

## Install

```
/plugin marketplace add portkeys/qol-plugins
/plugin install shadow-me@qol-plugins
/shadow-me:setup
```

## Use

Any workflow that reaches a checkpoint runs it through the `shadow-me:checkpoint` skill; Claude
loads it on its own when `~/.shadow-me/rubric.md` exists and you are about to merge, deploy, etc.
To try it by hand on an open PR: "shadow this merge".

Replies, in chat or from your phone: `approve` / `block` / `stop`. Silence means stop.

## Files

All yours, outside the plugin, so updates never overwrite them:

```
~/.shadow-me/
├── rubric.md          # settings + your judgment; the gatekeeper reads it every call
├── decisions.jsonl    # one line per decision, plus your review marks
├── evidence/          # the bundle behind each decision
└── review-cursor      # last reviewed decision
```

Plugin layout:

```
shadow-me/
├── .claude-plugin/plugin.json
├── agents/gatekeeper.md            # read-only shadow, JSON verdict
├── skills/setup/SKILL.md           # /shadow-me:setup
├── skills/checkpoint/SKILL.md      # the checkpoint protocol + reaching you
├── skills/review/SKILL.md          # /shadow-me:review
├── templates/rubric.md
├── hooks/hooks.json                # read-only guard, only for the gatekeeper
├── scripts/gatekeeper-guard.sh
├── examples/                       # a filled-in rubric, evidence bundles and a decision log (Wen, the author, with made-up repos and data)
└── tests/                          # read-only guard tests, for contributors
```

## Examples

`examples/` shows what a few days of Shadow Me look like for Wen, the author. The repos, numbers and decisions are made up for illustration:

- `home/rubric.md`: a filled-in rubric, with one real-looking precedent in *My notes*.
- `evidence/`: four evidence bundles (a typo fix, a risky migration, an auth library upgrade,
  a post-deploy error spike). The gatekeeper approves, blocks, blocks and asks, in that order.
- `home/decisions.jsonl`: those four decisions with Wen's answers, ready for `/shadow-me:review`.

Read them to see what a good rubric and evidence bundle look like, or point the gatekeeper and
the review at them to try Shadow Me without a real repository.

## Contributing

`bash shadow-me/tests/gatekeeper-guard.test.sh` checks that the gatekeeper's read-only guard
still refuses every write and allows the reads it needs.
