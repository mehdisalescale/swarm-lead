#!/usr/bin/env bash
# Dashboard: show state of all agents
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/config.sh"
source "$SCRIPT_DIR/lib/zellij.sh"

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║              SWARM STATUS — session: $SWARM_SESSION"
echo "║              $(date '+%Y-%m-%d %H:%M:%S')"
echo "╠══════════════════════════════════════════════════════════════╣"

# Tab status from zellij
echo "║ TABS:"
lead_index=$(get_tab_index_by_name "$LEAD_TAB_NAME" 2>/dev/null || echo "999")
index=1
while IFS= read -r tab_name; do
  if [[ "$index" == "$lead_index" ]]; then
    echo "║  [$index] $tab_name (LEAD - this tab)"
  else
    # Quick screen check
    dump_file=$(dump_tab "$index")
    last_line=$(tail -5 "$dump_file" 2>/dev/null | head -1 | sed 's/^[[:space:]]*//')
    if tail -20 "$dump_file" 2>/dev/null | grep -qE "Do you want to proceed|requires approval"; then
      state="BLOCKED (permission prompt)"
    elif tail -5 "$dump_file" 2>/dev/null | grep -qE "^❯ *$"; then
      state="IDLE (waiting for input)"
    elif tail -10 "$dump_file" 2>/dev/null | grep -qE "Running|Waiting"; then
      state="RUNNING"
    else
      state="ACTIVE"
    fi
    echo "║  [$index] $tab_name — $state"
  fi
  ((index++))
done < <(get_tab_names)

echo "╠══════════════════════════════════════════════════════════════╣"

# GitHub issues status
echo "║ GITHUB ISSUES:"
echo "║"
blocked=$(gh issue list -R "$SWARM_REPO" --label "$LABEL_BLOCKED" --json number,title --jq '.[] | "  #\(.number) \(.title)"' 2>/dev/null || true)
if [[ -n "$blocked" ]]; then
  echo "║ BLOCKED:"
  echo "$blocked" | while read -r line; do echo "║  $line"; done
fi

active=$(gh issue list -R "$SWARM_REPO" --label "$LABEL_IN_PROGRESS" --json number,title --jq '.[] | "  #\(.number) \(.title)"' 2>/dev/null || true)
if [[ -n "$active" ]]; then
  echo "║ IN PROGRESS:"
  echo "$active" | while read -r line; do echo "║  $line"; done
fi

review=$(gh issue list -R "$SWARM_REPO" --label "$LABEL_NEEDS_REVIEW" --json number,title --jq '.[] | "  #\(.number) \(.title)"' 2>/dev/null || true)
if [[ -n "$review" ]]; then
  echo "║ NEEDS REVIEW:"
  echo "$review" | while read -r line; do echo "║  $line"; done
fi

echo "╠══════════════════════════════════════════════════════════════╣"
total_open=$(gh issue list -R "$SWARM_REPO" --state open --json number --jq '. | length' 2>/dev/null || echo "0")
total_closed=$(gh issue list -R "$SWARM_REPO" --state closed --json number --jq '. | length' 2>/dev/null || echo "0")
echo "║ TOTALS: $total_open open, $total_closed closed"
echo "╚══════════════════════════════════════════════════════════════╝"
