#!/usr/bin/env bash
# Zellij interaction helpers

source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

mkdir -p "$DUMP_DIR"

# Get all tab names as array
get_tab_names() {
  zellij action query-tab-names 2>/dev/null
}

# Get tab count
get_tab_count() {
  get_tab_names | wc -l
}

# Dump a specific tab's screen
dump_tab() {
  local tab_index="$1"
  local output="$DUMP_DIR/tab_${tab_index}.txt"
  local current_tab
  current_tab=$(get_current_tab_index)

  zellij action go-to-tab "$tab_index" 2>/dev/null
  sleep 0.3
  zellij action dump-screen "$output" 2>/dev/null
  # Return to original tab
  zellij action go-to-tab "$current_tab" 2>/dev/null
  echo "$output"
}

# Dump all tabs except lead
dump_all_tabs() {
  local tab_count
  tab_count=$(get_tab_count)
  local lead_index
  lead_index=$(get_tab_index_by_name "$LEAD_TAB_NAME")

  for i in $(seq 1 "$tab_count"); do
    if [[ "$i" != "$lead_index" ]]; then
      dump_tab "$i"
    fi
  done
}

# Get tab index by name
get_tab_index_by_name() {
  local name="$1"
  local index=1
  while IFS= read -r tab_name; do
    if [[ "$tab_name" == "$name" ]]; then
      echo "$index"
      return 0
    fi
    ((index++))
  done < <(get_tab_names)
  return 1
}

# Get current tab index (best effort — uses lead tab name)
get_current_tab_index() {
  get_tab_index_by_name "$LEAD_TAB_NAME" 2>/dev/null || echo "7"
}

# Send approval to a tab (select option number)
approve_tab() {
  local tab_index="$1"
  local option="${2:-1}"
  local current_tab
  current_tab=$(get_current_tab_index)

  zellij action go-to-tab "$tab_index" 2>/dev/null
  sleep 0.3
  zellij action write-chars "$option"
  sleep 0.2
  zellij action go-to-tab "$current_tab" 2>/dev/null
}

# Send Enter to a tab
send_enter() {
  local tab_index="$1"
  local current_tab
  current_tab=$(get_current_tab_index)

  zellij action go-to-tab "$tab_index" 2>/dev/null
  sleep 0.3
  zellij action write 10
  sleep 0.2
  zellij action go-to-tab "$current_tab" 2>/dev/null
}

# Write arbitrary text to a tab
write_to_tab() {
  local tab_index="$1"
  local text="$2"
  local current_tab
  current_tab=$(get_current_tab_index)

  zellij action go-to-tab "$tab_index" 2>/dev/null
  sleep 0.3
  zellij action write-chars "$text"
  sleep 0.2
  zellij action go-to-tab "$current_tab" 2>/dev/null
}
