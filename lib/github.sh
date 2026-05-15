#!/usr/bin/env bash
# GitHub coordination helpers

source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

# Create a task issue and assign to an agent/tab
create_task() {
  local title="$1"
  local body="$2"
  local agent_label="$3"  # e.g., "agent/tab-2"
  local priority="${4:-p1-normal}"

  gh issue create -R "$SWARM_REPO" \
    --title "$title" \
    --body "$body" \
    --label "$agent_label,$LABEL_IN_PROGRESS,$priority" 2>&1
}

# Post a comment on an issue (agent progress, lead instructions, etc.)
comment_issue() {
  local issue_number="$1"
  local body="$2"

  gh issue comment "$issue_number" -R "$SWARM_REPO" --body "$body" 2>&1
}

# Update issue labels (status transitions)
set_issue_status() {
  local issue_number="$1"
  local new_status="$2"  # blocked, in-progress, done, needs-review

  # Remove all status labels first
  for label in "$LABEL_BLOCKED" "$LABEL_IN_PROGRESS" "$LABEL_DONE" "$LABEL_NEEDS_REVIEW" "$LABEL_APPROVED"; do
    gh issue edit "$issue_number" -R "$SWARM_REPO" --remove-label "$label" 2>/dev/null
  done

  # Add new status
  gh issue edit "$issue_number" -R "$SWARM_REPO" --add-label "status/${new_status}" 2>&1
}

# Get all blocked issues
get_blocked_issues() {
  gh issue list -R "$SWARM_REPO" --label "$LABEL_BLOCKED" --json number,title,labels,body --jq '.[] | "\(.number)\t\(.title)"' 2>&1
}

# Get all in-progress issues
get_active_issues() {
  gh issue list -R "$SWARM_REPO" --label "$LABEL_IN_PROGRESS" --json number,title,labels --jq '.[] | "\(.number)\t\(.title)\t\(.labels | map(.name) | join(","))"' 2>&1
}

# Get latest comments on an issue
get_latest_comments() {
  local issue_number="$1"
  local count="${2:-5}"
  gh api "repos/${SWARM_REPO}/issues/${issue_number}/comments?per_page=${count}&sort=created&direction=desc" \
    --jq '.[] | "[\(.created_at)] \(.body[0:200])"' 2>&1
}

# Create agent labels if they don't exist
setup_labels() {
  local labels=(
    "agent/tab-1:0E8A16:Agent in tab 1"
    "agent/tab-2:1D76DB:Agent in tab 2"
    "agent/tab-3:D93F0B:Agent in tab 3"
    "agent/tab-4:FBCA04:Agent in tab 4"
    "agent/tab-5:5319E7:Agent in tab 5"
    "agent/tab-6:B60205:Agent in tab 6"
    "status/blocked:D93F0B:Agent is blocked and needs help"
    "status/in-progress:0E8A16:Work in progress"
    "status/done:1D76DB:Task completed"
    "status/needs-review:FBCA04:Needs lead review"
    "status/approved:0E8A16:Approved by lead"
    "p0-critical:B60205:Critical priority"
    "p1-normal:FBCA04:Normal priority"
    "p2-low:C5DEF5:Low priority"
    "type/task:0075CA:A task for an agent"
    "type/decision:D4C5F9:Needs a decision from lead or human"
    "type/coordination:BFD4F2:Cross-agent coordination"
  )

  for entry in "${labels[@]}"; do
    IFS=: read -r name color desc <<< "$entry"
    gh label create "$name" -R "$SWARM_REPO" --color "$color" --description "$desc" --force 2>/dev/null
  done
  echo "Labels ready"
}

# Create a "blocked" issue when an agent needs a decision
request_decision() {
  local issue_number="$1"
  local question="$2"
  local options="$3"  # newline-separated options

  comment_issue "$issue_number" "$(cat <<EOF
## Decision Needed

**Question:** $question

**Options:**
$options

@lead please advise.
EOF
)"
  set_issue_status "$issue_number" "blocked"
}

# Lead answers a decision
answer_decision() {
  local issue_number="$1"
  local answer="$2"

  comment_issue "$issue_number" "$(cat <<EOF
## Lead Decision

$answer

Unblocking — proceed.
EOF
)"
  set_issue_status "$issue_number" "in-progress"
}
