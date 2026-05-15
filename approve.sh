#!/usr/bin/env bash
# Smart approval engine for zellij tabs
# Reads screen dumps, classifies prompts, auto-approves safe ones

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/config.sh"
source "$SCRIPT_DIR/lib/zellij.sh"

# Detect if a screen dump contains a permission prompt
detect_prompt() {
  local dump_file="$1"
  local last_30
  last_30=$(tail -30 "$dump_file" 2>/dev/null || true)

  # Claude Code permission prompt patterns
  if echo "$last_30" | grep -qE "Do you want to proceed\?"; then
    echo "permission_prompt"
  elif echo "$last_30" | grep -qE "This command requires approval"; then
    echo "permission_prompt"
  elif echo "$last_30" | grep -qE "Command contains.*\(potential"; then
    echo "permission_prompt"
  elif echo "$last_30" | grep -qE "Esc to cancel.*Tab to amend"; then
    echo "permission_prompt"
  else
    echo "none"
  fi
}

# Extract the command being asked about
extract_command() {
  local dump_file="$1"
  # Grab lines between "Bash command" marker and the approval prompt
  local block
  block=$(tail -60 "$dump_file" | sed -n '/Bash command/,/Do you want to proceed\|requires approval\|Esc to cancel/p' | head -20)
  # Skip the "Bash command" header line and the prompt line, keep the command lines
  echo "$block" | sed '1d;/Do you want to proceed/d;/requires approval/d;/Esc to cancel/d' | sed 's/^[[:space:]]*//' | tr '\n' ' ' | sed 's/[[:space:]]*$//'
}

# Check if command matches auto-approve patterns
is_safe() {
  local cmd="$1"
  for pattern in "${AUTO_APPROVE_PATTERNS[@]}"; do
    if echo "$cmd" | grep -qE -- "$pattern"; then
      # But check dangerous patterns take priority
      for danger in "${DANGEROUS_PATTERNS[@]}"; do
        if echo "$cmd" | grep -qE -- "$danger"; then
          return 1
        fi
      done
      return 0
    fi
  done
  return 1
}

# Check if command is dangerous
is_dangerous() {
  local cmd="$1"
  for danger in "${DANGEROUS_PATTERNS[@]}"; do
    if echo "$cmd" | grep -qE -- "$danger"; then
      return 0
    fi
  done
  return 1
}

# Process one tab
process_tab() {
  local tab_index="$1"
  local tab_name="$2"
  local dump_file

  dump_file=$(dump_tab "$tab_index")
  local prompt_type
  prompt_type=$(detect_prompt "$dump_file")

  if [[ "$prompt_type" == "none" ]]; then
    echo "[$tab_name] No prompt detected"
    return 0
  fi

  local cmd
  cmd=$(extract_command "$dump_file")
  echo "[$tab_name] Prompt detected. Command: $cmd"

  if is_dangerous "$cmd"; then
    echo "[$tab_name] DANGEROUS — skipping, needs human approval"
    echo "  Command: $cmd"
    # Log to GitHub
    gh issue list -R "$SWARM_REPO" --label "agent/tab-${tab_index}" --state open --json number --jq '.[0].number' 2>/dev/null | while read -r issue_num; do
      [[ -n "$issue_num" ]] && gh issue comment "$issue_num" -R "$SWARM_REPO" \
        --body "**DANGEROUS command needs human approval in tab $tab_index:**\n\`\`\`\n$cmd\n\`\`\`" 2>/dev/null
    done
    return 1
  fi

  if is_safe "$cmd"; then
    echo "[$tab_name] AUTO-APPROVING: $cmd"
    approve_tab "$tab_index" "1"
    return 0
  fi

  # Unknown command — approve with caution but log it
  echo "[$tab_name] UNKNOWN pattern, auto-approving (not dangerous): $cmd"
  approve_tab "$tab_index" "1"
  return 0
}

# Main: process all tabs
main() {
  echo "=== Approval scan $(date '+%H:%M:%S') ==="
  local tab_count
  tab_count=$(get_tab_count)
  local lead_index
  lead_index=$(get_tab_index_by_name "$LEAD_TAB_NAME" 2>/dev/null || echo "999")

  local index=1
  while IFS= read -r tab_name; do
    if [[ "$index" != "$lead_index" ]]; then
      process_tab "$index" "$tab_name"
    fi
    ((index++))
  done < <(get_tab_names)
  echo "=== Scan complete ==="
}

main "$@"
