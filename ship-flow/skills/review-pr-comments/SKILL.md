---
name: review-pr-comments
description: Process and respond to GitHub PR review comments, from people or review bots. Fetches every review comment, decides accept or reject for each, implements the accepted fixes, pushes, and replies on each thread with the reason. Use when the user wants to address, handle or respond to PR review comments, code review feedback or reviewer suggestions ("address PR comments", "handle review feedback", "review-pr-comments").
---

# Review PR Comments

Fetch all review comments on a GitHub PR, evaluate each one, implement accepted fixes, and
reply on GitHub explaining each decision.

Invoked with an optional PR number: `/ship-flow:review-pr-comments 98`, or none to use the
current branch's PR.

## 1. PR and repo

```bash
gh pr view --json number -q .number                               # when no number is given
gh repo view --json owner,name -q '"\(.owner.login)/\(.name)"'
```

## 2. Fetch the comments

```bash
gh api repos/{owner}/{repo}/pulls/{number}/comments --paginate
```

- `--paginate` matters: the default page is 30, and a long review with its replies crosses it.
- Review content is in these **inline review comments**. `gh pr view --json comments` returns
  the conversation tab only and never contains them.
- Process top-level comments only (`in_reply_to_id` is null); read their replies for context.
- Skip comments authored by the current user (`gh api user -q .login`), and top-level comments
  that already have a reply from them.

## 3. Evaluate each comment

Read the referenced file and its surroundings. Decide **accept** or **reject**.

Accept when the suggestion:

- fixes a real bug, logic error or edge case;
- improves readability, naming or clarity;
- brings the code in line with the project's conventions;
- adds a missing test, validation or error handling;
- is a straightforward improvement with little risk.

Reject when the suggestion:

- rests on a misunderstanding of the code or the requirements;
- would over-engineer or add complexity the change does not need;
- conflicts with the project's conventions or architecture;
- is purely stylistic with no measurable benefit;
- would break existing behaviour or tests.

A comment from a **person** that you would reject, or that is contentious, is not yours to
settle: show it to the user with your reasoning and wait, rather than replying for them.

## 4. Implement the accepted fixes

- Make the changes.
- Run the lint and format the project actually uses. `.pre-commit-config.yaml`, when present,
  is the source of truth (`pre-commit run --files <changed files>`); otherwise the scripts in
  the project's manifest. Do not assume a tool the project does not depend on.
- Run the tests when the change is more than trivial.
- Commit on the PR's branch with a message that names the PR (`Address PR #98 review feedback`)
  and push. Never commit to the default branch.

## 5. Reply to every comment

```bash
gh api repos/{owner}/{repo}/pulls/{number}/comments/{comment_id}/replies -X POST -f body="..."
```

Use the `/replies` route; posting to `/pulls/{number}/comments` with `in_reply_to_id` is
rejected.

- **Accepted**: what changed, with the commit. "Good catch, fixed in abc1234: added the nil
  check for that case."
- **Rejected**: the technical reason, respectfully. "This is intentional because <reason>; the
  abstraction would add complexity without a benefit here."

Short, specific, professional.

A review bot reviews once per request. After pushing fixes, ask for another pass if you want
one (Copilot: `gh pr comment <n> --body "@copilot review"`).

## 6. Summary

| Comment | File | Decision | Reason |
|---|---|---|---|
| the reviewer's point | path/to/file.py:42 | Accepted / Rejected | brief explanation |

Report the accepted and rejected counts, and for each rejected comment whether it flagged a
possible bug or only style (the merge gate reads that).
