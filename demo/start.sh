#!/usr/bin/env bash
# Starts the fake Jira and an isolated tmux with the plugin loaded, for recording (vhs) or trying it out.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
PORT=18080
python3 "$ROOT/fake-jira/server.py" --port "$PORT" 2>/dev/null &
trap 'kill $! 2>/dev/null; TMUX_TMPDIR="$TMP" tmux kill-server 2>/dev/null; rm -rf "$TMP"' EXIT

export XDG_CONFIG_HOME="$TMP/xdg" TMUX_TMPDIR="$TMP" TMUX_PLUGIN_MANAGER_PATH="$TMP/plugins" PATH="$ROOT/demo/bin:$PATH"
unset TMUX
mkdir -p "$XDG_CONFIG_HOME/tmux-jira" "$TMUX_TMPDIR"
cat >"$XDG_CONFIG_HOME/tmux-jira/config" <<CFG
JIRA_URL="http://127.0.0.1:$PORT"
JIRA_TOKEN_CMD="echo fake-token"
JIRA_EXCLUDED_STATUSES="Waiting for customer, Awaiting approval"
CFG
for _ in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/browse/DEMO-101" && break; sleep 0.1; done
tmux -f "$ROOT/demo/tmux.conf" new-session -s demo -c "$TMP"
