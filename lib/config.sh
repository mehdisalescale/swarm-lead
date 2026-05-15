#!/usr/bin/env bash
# Swarm configuration

SWARM_REPO="mehdisalescale/swarm-lead"
SWARM_SESSION="${SWARM_SESSION:-ger}"
LEAD_TAB_NAME="lead"
POLL_INTERVAL="${POLL_INTERVAL:-30}"
DUMP_DIR="/tmp/swarm-dumps"

# Labels
LABEL_BLOCKED="status/blocked"
LABEL_IN_PROGRESS="status/in-progress"
LABEL_DONE="status/done"
LABEL_NEEDS_REVIEW="status/needs-review"
LABEL_APPROVED="status/approved"

# Approval policy: patterns that are auto-approved
AUTO_APPROVE_PATTERNS=(
  "gh issue create"
  "gh issue list"
  "gh issue close"
  "gh issue edit"
  "gh label create"
  "gh label list"
  "gh project create"
  "gh project item-add"
  "gh project list"
  "gh api repos/.*/milestones"
  "gh api repos/.*/labels"
  "gh api repos/.*/discussions"
  "gh api graphql"
  "gh pr create"
  "gh pr list"
  "gh pr view"
  "gh release create"
  "npm install"
  "npm run build"
  "npm test"
  "cargo build"
  "cargo test"
  "swift build"
  "swift test"
  "git add"
  "git commit"
  "git status"
  "git diff"
  "git log"
  "git branch"
  "git checkout"
  "git switch"
  "python3 -c"
  "cat "
  "ls "
  "mkdir"
  "jq "
  "curl "
  "zellij "
  "echo "
  "git push"
  "git worktree"
  "gh repo"
  "gh search"
)

# Patterns that ALWAYS need human approval
DANGEROUS_PATTERNS=(
  "git push.*--force"
  "git reset --hard"
  "rm -rf"
  "drop table"
  "git branch -D"
  "git push.*main"
  "git push.*master"
  "--no-verify"
  "sudo "
)

# Tab-to-project mapping (updated at runtime)
declare -A TAB_PROJECTS
