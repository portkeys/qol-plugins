# My ship-flow config

Personal file. Lives in `~/.ship-flow/config.md`, never in a team repo. Every ship-flow skill
reads the Settings block before it acts. Edit it by hand or with `/ship-flow:setup`.

## Settings

```yaml
owner: {{owner}}                  # how the skills refer to you
tracker:
  kind: {{tracker}}               # linear | github
  team: "{{team}}"                # Linear team name; empty for github
  states:                         # your tracker's names for these four moments
    ready: "{{state_ready}}"      # a ticket that may be started
    started: "{{state_started}}"
    in_review: "{{state_review}}"
    done: "{{state_done}}"
branch: "{{branch}}"              # {user}, {id} (ticket id, lowercase), {slug}
pr_title: "{{pr_title}}"          # {ID} (ticket id as written), {summary}
merge: {{merge}}                  # squash | merge | rebase
review_bot: {{review_bot}}        # copilot | none | <login of another review bot>
wave_cap: {{wave_cap}}            # ship-epic: tickets implemented in parallel per wave
checkpoints: {{checkpoints}}      # shadow-me | ask
                                  # shadow-me = run each gate through shadow-me:checkpoint
                                  # ask       = ask me in chat at each gate
worker_preamble: ""               # optional sentence put first in every ticket subagent's prompt
repos:
  default:
    deploy: {{deploy}}            # merge-only | on-merge | gated  (see below)
    prod_check: "{{prod_check}}"  # how to prove prod serves the merge, e.g. a version URL; may be empty
    pipeline_notes: ""            # optional path to your own notes for this pipeline
{{repos}}
```

`deploy` per repo:

| style | what happens after merge | gates |
|---|---|---|
| `merge-only` | nothing to watch; merged is finished | `merge` |
| `on-merge` | the host deploys the default branch by itself (Vercel, Netlify, Pages, ...) | `merge`, `post_deploy` |
| `gated` | a CI pipeline deploys to staging, then waits at a manual approval before prod | `merge`, `deploy`, `post_deploy` |

Add one entry under `repos:` for each repository that differs from `default`, keyed by
`owner/name`. A repo entry may also override `tracker` (`linear` or `github`) and
`review_bot` for that repository.

## Pipeline notes

Anything a repo's pipeline needs that the skills cannot guess: the CI commands to find and
approve the prod hold, which job names matter, how to roll back, a smoke check to run after
every deploy. Write them here under a `### owner/name` heading, or keep them in a private file
and point `pipeline_notes` at it. `babysit-deployment` reads them in full at the deploy stage;
**where they differ from the skill, your notes win.**
