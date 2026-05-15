#!/usr/bin/env bash
# Dispatch a task to an agent tab via GitHub issue
# Usage: ./dispatch.sh --tab 3 --title "Build X" --body "Details..." --criteria "Tests pass"

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/config.sh"
source "$SCRIPT_DIR/lib/github.sh"
source "$SCRIPT_DIR/lib/zellij.sh"

TAB=""
TITLE=""
BODY=""
CRITERIA=""
PRIORITY="p1-normal"

while [[ $# -gt 0 ]]; do
  case $1 in
    --tab) TAB="$2"; shift 2 ;;
    --title) TITLE="$2"; shift 2 ;;
    --body) BODY="$2"; shift 2 ;;
    --criteria) CRITERIA="$2"; shift 2 ;;
    --priority) PRIORITY="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

if [[ -z "$TAB" || -z "$TITLE" ]]; then
  echo "Usage: ./dispatch.sh --tab <N> --title <title> [--body <body>] [--criteria <criteria>] [--priority p0-critical|p1-normal|p2-low]"
  exit 1
fi

# Build issue body
ISSUE_BODY="## Task

${BODY:-$TITLE}

## Accept Criteria

${CRITERIA:-No specific criteria — use best judgment.}

## Agent Assignment

- **Tab:** $TAB
- **Session:** $SWARM_SESSION
- **Dispatched:** $(date -Iseconds)

## Instructions for Agent

Read this issue for your task. Post progress as comments. When blocked, add a comment with your question and the lead will answer here. When done, comment with results and request review.
"

# Create issue
ISSUE_URL=$(create_task "$TITLE" "$ISSUE_BODY" "agent/tab-${TAB}" "$PRIORITY")
echo "Created: $ISSUE_URL"

# Notify the agent tab by typing the issue URL into their prompt
ISSUE_NUM=$(echo "$ISSUE_URL" | grep -oE '[0-9]+$')
INSTRUCTION="Check issue #${ISSUE_NUM} for your task: ${ISSUE_URL} — read it and start working. Post progress as comments on the issue."

write_to_tab "$TAB" "$INSTRUCTION"
send_enter "$TAB"

echo "Dispatched to tab $TAB"
