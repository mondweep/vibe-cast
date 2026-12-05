#!/usr/bin/env bash
# File the verification findings upstream under YOUR GitHub account, using your own gh login.
# Usage:  ./file_upstream.sh            dry run: prints what it would do, posts nothing
#         ./file_upstream.sh --go       actually files advisories, issues and PRs
# Needs: gh (logged in, with `workflow` scope for the Slean PR), git, a POSIX shell.
# Safe to re-run: it records what it filed in .filed.log and skips anything already there.
set -euo pipefail
cd "$(dirname "$0")"
GO=0; [[ "${1:-}" == "--go" ]] && GO=1
LOG=.filed.log; touch "$LOG"
ME=$(gh api user -q .login)
echo "Filing as GitHub user: $ME   (mode: $([[ $GO == 1 ]] && echo LIVE || echo DRY RUN))"

title_of() { sed -n '1s/^title: //p' "$1"; }
body_of()  { awk 'f{print} /^---$/ && !f {f=1}' "$1"; }
sev_of()   { sed -n 's/^severity: //p' "$1" | head -1; }
done_already() { grep -qxF "$1" "$LOG"; }
mark() { echo "$1" >> "$LOG"; }

advisory() { # repo file
  local repo=$1 f=$2 key="advisory $1 $2"
  done_already "$key" && { echo "skip (done): $key"; return; }
  local enabled
  enabled=$(gh api "repos/$repo/private-vulnerability-reporting" -q .enabled 2>/dev/null || echo false)
  echo "== Private advisory -> $repo: $(title_of "$f")  [private reporting enabled: $enabled]"
  if [[ $GO == 1 ]]; then
    if [[ $enabled == true ]]; then
      body_of "$f" > /tmp/adv-body.md
      gh api -X POST "repos/$repo/security-advisories/reports" \
        -f summary="$(title_of "$f")" -F description=@/tmp/adv-body.md \
        -f severity="$(sev_of "$f")" -q .html_url
      mark "$key"
    else
      echo "   Private reporting is OFF for $repo. Not posting publicly."
      echo "   Send $f by email to the address in the owner's SECURITY.md (ruvnet: security@ruv.net)."
    fi
  fi
}

issue() { # repo file
  local repo=$1 f=$2 key="issue $1 $2"
  done_already "$key" && { echo "skip (done): $key"; return; }
  echo "== Issue -> $repo: $(title_of "$f")"
  if [[ $GO == 1 ]]; then
    body_of "$f" > /tmp/issue-body.md
    gh issue create --repo "$repo" --title "$(title_of "$f")" --body-file /tmp/issue-body.md
    mark "$key"
  fi
}

pr() { # repo branch file apply-fn
  local repo=$1 br=$2 f=$3 fn=$4 key="pr $1 $2"
  done_already "$key" && { echo "skip (done): $key"; return; }
  echo "== PR -> $repo ($br): $(title_of "$f")"
  [[ $GO == 1 ]] || return 0
  local name=${repo#*/} base tmp
  base=$(gh api "repos/$repo" -q .default_branch)
  gh repo fork "$repo" --clone=false --remote=false >/dev/null 2>&1 || true
  sleep 5
  tmp=$(mktemp -d)
  git clone -q "https://github.com/$repo.git" "$tmp/r"
  ( cd "$tmp/r"
    git checkout -q -b "$br" "origin/$base"
    "$fn"
    git add -A
    git commit -q -F - <<EOF
$(title_of "$HERE/$f")

See the pull request description for details.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
    gh auth setup-git >/dev/null 2>&1 || true
    git push -q "https://github.com/$ME/$name.git" "$br"
  )
  body_of "$f" > /tmp/pr-body.md
  gh pr create --repo "$repo" --base "$base" --head "$ME:$br" \
    --title "$(title_of "$f")" --body-file /tmp/pr-body.md
  mark "$key"
}

HERE=$(pwd)
apply_la_kernel() { git apply "$HERE/prs/lean-agentic-kernel-lift.diff"; }
apply_la_parser() { git apply "$HERE/prs/lean-agentic-parser-depth.diff"; }
apply_slean_ci()  { mkdir -p .github/workflows; tail -n +4 ci/check.yml > .github/workflows/check.yml; git rm -q ci/check.yml; }

# 1. Private security reports first
advisory ruvnet/QuDAG advisories/qudag-mcp-server.md
advisory ruvnet/QuDAG advisories/qudag-protocol-auth.md

# 2. Public issues
issue agenticsorg/lean-agentic issues/lean-agentic-1-soundness.md
issue agenticsorg/lean-agentic issues/lean-agentic-2-add-decl-agent-validation.md
issue agenticsorg/lean-agentic issues/lean-agentic-3-perf-build.md
issue ruvnet/QuDAG issues/qudag-1-status-vs-readme.md
issue ruvnet/QuDAG issues/qudag-2-fuzz-build.md
issue ruvnet/QuDAG issues/qudag-3-supply-chain.md
issue ruvnet/ruflo issues/ruflo-aidefence.md
issue ruvnet/midstream issues/midstream-aimds.md
issue ruvnet/ruqu issues/ruqu-qubits.md
issue ruvnet/rvm issues/rvm-workbench.md

# 3. Pull requests
pr agenticsorg/lean-agentic fix-debruijn-lifting prs/lean-agentic-kernel-lift.md apply_la_kernel
pr agenticsorg/lean-agentic parser-depth-limit prs/lean-agentic-parser-depth.md apply_la_parser
pr romainsimon/slean enable-ci prs/slean-ci.md apply_slean_ci

echo "Done. Filed items are listed in $(pwd)/$LOG"
