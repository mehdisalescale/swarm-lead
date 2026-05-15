#!/usr/bin/env bash
# Main polling loop — the swarm lead
# Monitors all tabs, auto-approves safe commands, logs to GitHub
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/config.sh"

LOG_FILE="/tmp/swarm-lead.log"

log() {
  echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

# One-time setup
setup() {
  log "Setting up swarm-lead labels..."
  source "$SCRIPT_DIR/lib/github.sh"
  setup_labels
  log "Setup complete"
}

# Main loop
run() {
  log "Swarm lead starting — session: $SWARM_SESSION, interval: ${POLL_INTERVAL}s"
  log "Press Ctrl+C to stop"
  echo ""

  local cycle=0
  while true; do
    ((cycle++))

    # Run approval scan
    log "--- Cycle $cycle ---"
    bash "$SCRIPT_DIR/approve.sh" 2>&1 | tee -a "$LOG_FILE"

    # Check GitHub for blocked issues every 3rd cycle
    if (( cycle % 3 == 0 )); then
      log "Checking GitHub for blocked issues..."
      source "$SCRIPT_DIR/lib/github.sh"
      blocked=$(get_blocked_issues 2>/dev/null || true)
      if [[ -n "$blocked" ]]; then
        log "BLOCKED ISSUES:"
        echo "$blocked" | while IFS=$'\t' read -r num title; do
          log "  #$num: $title"
        done
      fi
    fi

    # Status summary every 5th cycle
    if (( cycle % 5 == 0 )); then
      bash "$SCRIPT_DIR/status.sh" 2>&1 | tee -a "$LOG_FILE"
    fi

    sleep "$POLL_INTERVAL"
  done
}

case "${1:-run}" in
  setup) setup ;;
  run) run ;;
  once) bash "$SCRIPT_DIR/approve.sh" ;;
  status) bash "$SCRIPT_DIR/status.sh" ;;
  *) echo "Usage: ./lead.sh [setup|run|once|status]"; exit 1 ;;
esac
