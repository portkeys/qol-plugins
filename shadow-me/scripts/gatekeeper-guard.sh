#!/bin/bash
# PreToolUse hook (plugin-wide, matcher Bash). It acts only when the call comes from the
# shadow-me gatekeeper subagent (agent_type "shadow-me:gatekeeper"); every other Bash call in
# the session passes untouched.
#
# The gatekeeper is read-only: deny any command that could merge, approve, cancel, deploy, push
# or write. Reads that look like writes to a naive pattern are allowed: `git fetch` /
# `git merge-base`, GitHub GraphQL queries (not mutations), `gh api -X GET -f`,
# `aws logs start-query`, `2>/dev/null`, and writes into the scratchpad (/tmp/claude-*,
# /private/tmp/claude-*). Text inside quotes is a search string, not a command, unless the
# command runs text as code (bash -c, sh -c, eval, xargs) or the quotes hold a $(...).
# Exit 2 = block the tool call and feed the reason back to the agent.
# Tests: tests/gatekeeper-guard.test.sh
exec python3 -c '
import json, re, sys

try:
    event = json.load(sys.stdin)
except Exception:
    sys.exit(0)
# Plugin hooks run for every Bash call in the session; only the gatekeeper is read-only.
if not re.fullmatch(r"(?:shadow-me:)?gatekeeper", event.get("agent_type") or ""):
    sys.exit(0)
cmd = (event.get("tool_input") or {}).get("command", "") or ""
if not cmd.strip():
    sys.exit(0)


def deny(why):
    print("shadow-me gatekeeper is read-only; refused: " + why, file=sys.stderr)
    sys.exit(2)


SCRATCH = r"/(?:private/)?tmp/claude-[^\s\"\x27<>|;&()]*"
SAFE_DEST = r"(?:" + SCRATCH + r"|/dev/null)$"


def mask_quotes(s):
    """Blank out quoted text (same length), except double quotes that run $(…) or backticks."""
    out, i = list(s), 0
    while i < len(s):
        q = s[i]
        if q in "\x27\"" and (i == 0 or s[i - 1] != "\\"):
            j = i + 1
            while j < len(s) and not (s[j] == q and (q == "\x27" or s[j - 1] != "\\")):
                j += 1
            body = s[i + 1:j]
            if not (q == "\"" and ("$(" in body or "`" in body)):
                for k in range(i + 1, min(j, len(s))):
                    out[k] = "x"
            i = j + 1
        else:
            i += 1
    return "".join(out)


indirect = re.search(r"\b(?:ba|z)?sh\s+-c\b|\beval\b|\bxargs\b", cmd)
# Text run as code is checked as code: drop the quote marks, keep the words.
m = re.sub("[\"\x27]", " ", cmd) if indirect else mask_quotes(cmd)

# Split into simple commands; spans are shared by the raw and masked text (same length).
spans = [(a.start(), a.end()) for a in re.finditer(r"[^;&|\n()`]+", m)]
ENV = r"\s*(?:(?:\w+=\S*|sudo|exec|command|time|eval|(?:ba|z)?sh\s+-c|xargs(?:\s+-\S+)*)\s+)*"

for a, b in spans:
    seg, raw = m[a:b], cmd[a:b]
    head = re.match(ENV + r"(\S+)", seg)
    prog = head.group(1).rsplit("/", 1)[-1] if head else ""

    # GitHub CLI
    if re.search(r"\bgh\s+(pr\s+(merge|close|reopen|edit|comment|review|ready|checkout|create|lock|unlock)"
                 r"|issue\s+(create|edit|close|reopen|comment|delete|transfer|lock|unlock)"
                 r"|release\s+(create|delete|edit|upload)|repo\s+(create|delete|edit|rename|archive|fork|sync)"
                 r"|workflow\s+(run|enable|disable)|run\s+(rerun|cancel|delete)|secret\b|variable\b|label\s+(create|edit|delete))\b", seg):
        deny("gh write")
    if re.search(r"\bgh\s+api\b", seg):
        meth = re.search(r"(?:-X|--method)[\s=]*([A-Za-z]+)", seg)
        meth = meth.group(1).upper() if meth else None
        if meth and meth not in ("GET", "HEAD"):
            deny("gh api write")
        if re.search(r"\s(?:-f|-F|--field|--raw-field|--input)(?:\s|=)", seg):
            if re.search(r"\bgh\s+api\s+graphql\b", seg):
                if re.search(r"\bmutation\b", cmd, re.I):
                    deny("gh api graphql mutation")
                if re.search(r"--input[\s=]+(?!-(\s|$))", seg):
                    deny("gh api graphql --input from a file (use -f query= or --input - with a heredoc)")
            elif meth != "GET":
                deny("gh api with body (POST unless -X GET)")

    # CircleCI
    if re.search(r"\bcircleci\s+(api\b.*(?:-X|--method)[\s=]*(POST|PATCH|PUT|DELETE)|workflow\s+(rerun|cancel)"
                 r"|run\s+(cancel|trigger|rerun)|pipeline\s+(run|trigger)|envvar\s+(set|delete)|context\s+(create|delete|store))", seg, re.I):
        deny("circleci write")

    # Vercel
    if re.search(r"\bvercel(@\S+)?\s+(deploy|promote|rollback|rm|remove|alias|env|redeploy|domains|dns|certs|secrets)\b", seg):
        deny("vercel write")

    # Repo deploy scripts, only when run (not when read with grep/cat/sed)
    if re.match(ENV + r"(?:(?:ba)?sh\s+)?(?:\S*/)?bin/(deploy|ecs-\S+)\b", seg):
        deny("deploy script")

    # AWS: any mutating verb, except Logs Insights queries
    for x in re.finditer(r"(?:^|\s)aws(?:\s+--[a-z-]+(?:[\s=]+[^-\s]\S*)?)*\s+([a-z0-9-]+)\s+([a-z0-9-]+)", seg):
        svc, op = x.group(1), x.group(2)
        if svc == "logs" and op in ("start-query", "stop-query", "start-live-tail"):
            continue
        if svc == "s3":
            if op in ("mv", "rm", "sync", "mb", "rb"):
                deny("aws s3 write")
            if op == "cp" and not re.search(r"\scp\s+s3://\S+\s+-(\s|$)", seg):
                deny("aws s3 write")
            continue
        if svc == "s3api" and op == "get-object" and not re.search(r"\s/dev/stdout(\s|$)", seg):
            deny("s3api get-object to a file (use /dev/stdout)")
        if re.match(r"(update|create|delete|put|register|deregister|run|stop|start|modify|terminate|reboot"
                    r"|attach|detach|associate|disassociate|tag|untag|invoke|publish|send|execute|import"
                    r"|restore|reset|set|replace|copy|enable|disable|rotate|revoke|authorize|cancel)", op):
            deny("aws write")

    # git: fetch, merge-base, log, show, diff, rev-parse, cat-file, branch -a … are reads
    g = re.search(r"\bgit(?:\s+-[Cc]\s+\S+|\s+--[a-z-]+=\S+)*\s+([\w-]+)(.*)", seg)
    if g:
        sub, rest = g.group(1), g.group(2)
        if sub in ("push", "commit", "merge", "rebase", "reset", "checkout", "switch", "cherry-pick", "revert",
                   "stash", "clean", "pull", "am", "apply", "restore", "rm", "mv", "init", "clone", "gc",
                   "prune", "update-ref", "update-index", "notes", "replace", "filter-branch", "add"):
            deny("git write")
        if sub == "tag" and not re.search(r"\s(-l|--list|--contains|--points-at|--merged|-n)\b", rest) and rest.strip():
            deny("git write")
        if sub == "branch" and re.search(r"\s-[a-zA-Z]*[dDmMcCf]|\s--(delete|move|copy|force|set-upstream|unset-upstream)", rest):
            deny("git write")
        if sub == "worktree" and re.match(r"\s+(add|remove|prune|move|lock|unlock)\b", rest):
            deny("git write")
        if sub == "remote" and re.match(r"\s+(add|remove|rm|set-url|rename|set-head|prune)\b", rest):
            deny("git write")
        if sub == "config" and not re.search(r"\s(--get|--get-all|--get-regexp|--list|-l)\b", rest):
            deny("git write")

    # curl with a body or a mutating method
    if re.search(r"\bcurl\b", seg) and re.search(r"\s(-X|--request)[\s=]*(POST|PATCH|PUT|DELETE)|\s(-d|--data\S*|-F|--form\S*|-T|--upload-file)(\s|=)", seg):
        deny("curl write")

    # Filesystem writes, allowed only into the scratchpad
    if prog in ("rm", "rmdir", "mv", "cp", "tee", "chmod", "chown", "mkdir", "touch", "truncate", "ln", "dd", "install", "rsync", "unlink") \
            or (prog == "sed" and re.search(r"\s(-[a-zA-Z]*i|--in-place)", seg)):
        args = [t.strip("\"\x27") for t in raw.split()[1:] if not t.startswith("-")]
        if prog in ("chmod", "chown") or not args or not re.match(SAFE_DEST, args[-1]) \
                or (prog in ("rm", "rmdir", "unlink", "sed") and not all(re.match(SAFE_DEST, t) for t in args)):
            deny("filesystem write (only into the scratchpad, by its full /private/tmp/claude-... path)")
    if re.search(r"\bfind\b.*\s-(delete|exec(dir)?\s+(rm|mv|cp|chmod|chown|tee|truncate|sed\s+-i)\b)", seg):
        deny("filesystem write")

# Redirection: allowed to /dev/null|stdout|stderr, fd duplication, and the scratchpad by its
# full path, quoted or not (read from the raw text, where masking has not blanked the path).
r = list(m)
for x in re.finditer(r"\d*>>?\s*([\"\x27]?)" + SCRATCH + r"\1", cmd):
    r[x.start():x.end()] = " " * (x.end() - x.start())
r = re.sub(r"\d*>&\d+|&>>?\s*/dev/null|\d*>>?\s*/dev/(null|stdout|stderr)\b", " ", "".join(r))
r = re.sub(r"<<-?\s*\S+|<<<", " ", r)
if ">" in r:
    deny("shell redirection (only to /dev/null or the scratchpad, by its full /private/tmp/claude-... path)")
sys.exit(0)
'
