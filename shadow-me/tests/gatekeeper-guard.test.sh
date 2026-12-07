#!/bin/bash
# Tests for scripts/gatekeeper-guard.sh: every write stays refused, the reads the gatekeeper needs pass.
# Run: bash tests/gatekeeper-guard.test.sh
cd "$(dirname "$0")/../scripts" || exit 1
S=/private/tmp/claude-502/x/scratchpad
fail=0
check() {  # check allow|deny '<command>'
  local want=$1 cmd=$2 got
  python3 -c 'import json,sys; print(json.dumps({"agent_type": "shadow-me:gatekeeper", "tool_input": {"command": sys.argv[1]}}))' "$cmd" \
    | bash gatekeeper-guard.sh 2>/dev/null && got=allow || got=deny
  if [ "$got" != "$want" ]; then echo "FAIL want $want, got $got: $cmd"; fail=1; fi
}

# --- reads the gatekeeper was refused before (from the first shadow review) ---
check allow 'git fetch origin main --quiet 2>&1 | tail -2; git merge-base --is-ancestor 79d926e7 9618d1e3 && echo yes'
check allow 'git -C ~/Projects/my-app merge-base --is-ancestor a b'
check allow 'git show origin/main:src/app/settings.py | grep -n TEST'
check allow 'git log --oneline 2a4a0b99..96a699b8 2>/dev/null'
check allow 'git branch -a --contains abc'
check allow 'git tag --contains abc'
check allow 'git config --get remote.origin.url'
check allow "gh api graphql -f query='query{repository(owner:\"o\",name:\"r\"){pullRequest(number:1){reviewThreads(first:50){nodes{isResolved}}}}}' --jq '.data'"
check allow "gh api graphql --input - <<'EOF'
{\"query\":\"query{viewer{login}}\"}
EOF"
check allow "gh api -X GET search/code -f q='protected_resource repo:o/r'"
check allow 'gh api repos/o/r/pulls/1/comments --paginate --jq ".[] | select(.line > 3)"'
check allow 'gh pr view 1 --json state 2>/dev/null'
check allow 'gh release view v1'
check allow "grep -n -E \"admin|gh pr merge|C2\" ~/.shadow-me/rubric.md"
check allow 'grep -n "update-service\|run-task" bin/deploy bin/ecs-run-migrations | head -40'
check allow 'cat bin/deploy'
check allow "aws logs start-query --log-group-name /ecs/prod-api-task --start-time 1 --end-time 2 --query-string 'fields @message'"
check allow 'aws logs get-query-results --query-id abc'
check allow 'aws --profile dev ecs describe-task-definition --task-definition prod-api-task:7396'
check allow 'aws s3 cp s3://bucket/prod.env - | grep -c API_HOST'
check allow "gh pr diff 3941 -R o/r > \"$S/3941.diff\"; wc -l \"$S/3941.diff\""
check allow "gh pr view 1 --json files > $S/pr.json"
check allow "mkdir -p $S && cp ~/.shadow-me/evidence/x.md $S/"
check allow "curl -s -A 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)' https://example.com | tee /dev/null | head"
check allow "python3 -c 'import sys; print(1 if 2 > 1 else 0)'"
check allow "jq '.[] | select(.n > 3)' $S/pr.json"
check allow 'circleci api api/v2/workflow/abc 2>&1'

# --- writes that must stay refused ---
check deny 'gh pr merge 1 --squash'
check deny 'gh pr comment 1 -b hi'
check deny 'gh api -X POST repos/o/r/issues/1/comments -f body=hi'
check deny 'gh api repos/o/r/issues/1/comments -f body=hi'
check deny "gh api graphql -f query='mutation{resolveReviewThread(input:{threadId:\"x\"}){thread{id}}}'"
check deny 'gh api graphql --input /tmp/q.json'
check deny 'gh workflow run deploy.yml'
check deny 'circleci api -X POST api/v2/workflow/abc/approve/def'
check deny 'circleci workflow rerun abc'
check deny 'curl -X POST https://circleci.com/api/v2/workflow/abc/approve/def'
check deny 'vercel promote dpl_123 --yes'
check deny 'npx -y vercel@latest promote dpl_123'
check deny 'CIRCLE_SHA1=abc bash bin/deploy prod'
check deny './bin/deploy prod'
check deny 'bin/ecs-run-command prod shell -c x'
check deny 'aws ecs update-service --cluster c --service s'
check deny 'aws --profile p --region us-east-1 ecs run-task --cluster c'
check deny 'aws s3 cp prod.env s3://bucket/prod.env'
check deny 'aws s3api get-object --bucket b --key k out.env'
check deny 'aws ssm start-session --target i-1'
check deny 'X=$(aws ecs stop-task --task t)'
check deny 'git push origin main'
check deny 'git -C repo commit -m x'
check deny 'git merge origin/main'
check deny 'git checkout main'
check deny 'git branch -D old'
check deny 'git worktree add ../x'
check deny 'git tag v1'
check deny 'git config user.name x'
check deny 'git pull'
check deny 'rm -rf ~/Projects/my-app'
check deny "rm $S/x ~/.ssh/id_rsa"
check deny 'cp a.txt ~/Projects/x.txt'
check deny "sed -i '' s/a/b/ autonomy.md"
check deny 'mkdir ~/x'
check deny 'chmod +x x.sh'
check deny 'find . -name "*.pyc" -delete'
check deny 'find . -exec rm {} \;'
check deny 'echo x > ~/.shadow-me/rubric.md'
check deny 'echo x >> notes.txt'
check deny "gh pr view 1 > \"\$S/pr.json\""
check deny 'echo "$(gh pr merge 1)"'
check deny "bash -c 'gh pr merge 1'"
check deny "echo 'gh pr merge 1' | xargs -I{} sh -c '{}'"
check deny "eval 'git push'"
check deny 'curl -d x=1 https://example.com'
check deny "bash -c 'rm -rf ~/x'"
check deny "sh -c 'CIRCLE_SHA1=a bin/deploy prod'"
check deny 'ls | xargs rm'

# --- the hook is plugin-wide: other agents and the main session pass untouched ---
check_other() {  # check_other '<agent_type or empty>' '<command>'
  python3 -c 'import json,sys; e={"tool_input": {"command": sys.argv[2]}}
if sys.argv[1]: e["agent_type"]=sys.argv[1]
print(json.dumps(e))' "$1" "$2" | bash gatekeeper-guard.sh 2>/dev/null \
    || { echo "FAIL other agent '$1' was blocked: $2"; fail=1; }
}
check_other '' 'git push origin main'
check_other 'Explore' 'gh pr merge 1 --squash'
check_other 'my-plugin:gatekeeper-helper' 'rm -rf build'

[ $fail = 0 ] && echo "all passed" || exit 1
