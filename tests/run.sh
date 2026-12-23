#!/usr/bin/env bash
# shellcheck disable=SC2317,SC2329,SC2034,SC2030,SC2031,SC2016  # functions are called indirectly by check; JIRA_JQL_MYTEAM is read by jira-lib
# Automated tests against the fake Jira. No real Jira, no real tmux config touched.
# Usage: tests/run.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
PORT=$((20000 + RANDOM % 20000))
FAKE_PID=""
fail=0 total=0

cleanup() {
  [[ -n "$FAKE_PID" ]] && kill "$FAKE_PID" 2>/dev/null
  TMUX_TMPDIR="$T/tmux" tmux kill-server 2>/dev/null
  TMUX_TMPDIR="$T/tmux2" tmux kill-server 2>/dev/null
  rm -rf "$T"
}
trap cleanup EXIT

check() { # check <name> <command...>
  local name="$1"; shift; total=$((total + 1))
  if "$@" >/dev/null 2>&1; then echo "ok   $name"; else echo "FAIL $name"; fail=$((fail + 1)); fi
}
has() { grep -qF -- "$2" <<<"$1"; }

mkdir -p "$T/tmux" "$T/xdg"
export TMPDIR="$T" XDG_CONFIG_HOME="$T/xdg" HOME="$T/home" TMUX_TMPDIR="$T/tmux"
mkdir -p "$HOME"
unset TMUX TMUX_PLUGIN_MANAGER_PATH

python3 "$ROOT/fake-jira/server.py" --port "$PORT" 2>/dev/null &
FAKE_PID=$!
for _ in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/browse/DEMO-101" && break; sleep 0.1; done

export TMUX_JIRA_VIEWS_CONFIG="$T/config"
cat >"$TMUX_JIRA_VIEWS_CONFIG" <<CFG
JIRA_URL="http://127.0.0.1:$PORT"
JIRA_TOKEN_CMD="echo fake-token"
JIRA_EXCLUDED_STATUSES="Waiting for customer, Awaiting approval"
CFG

# --- views and JQL (jira-lib.sh) ---
# shellcheck source=../scripts/jira-lib.sh
source "$ROOT/scripts/jira-lib.sh"
for v in current waiting all involved watching; do
  check "view '$v' has a JQL" test -n "$(jira_view_jql "$v")"
done
unknown_view() { ! jira_view_jql nope; }
check "unknown view is rejected" unknown_view
check "excluded statuses are in the JQL" has "$(jira_view_jql current)" 'not in ("Waiting for customer","Awaiting approval")'
JIRA_JQL_MYTEAM='project = X'; check "JIRA_JQL_<VIEW> overrides" test "$(jira_view_jql myteam)" = "project = X"

# --- config path: the pre-rename location is still read when it is the only one ---
legacy_path() ( unset TMUX_JIRA_VIEWS_CONFIG; export XDG_CONFIG_HOME="$T/legacy"; mkdir -p "$XDG_CONFIG_HOME/tmux-jira"
  echo 'JIRA_URL=http://x' >"$XDG_CONFIG_HOME/tmux-jira/config"; source "$ROOT/scripts/jira-lib.sh"; [[ "$TMUX_JIRA_VIEWS_CONFIG" == */tmux-jira/config ]] )
check "legacy ~/.config/tmux-jira/config is still read" legacy_path

# --- API through the fake Jira ---
myself() { curl -sf -H "Authorization: Bearer $1" "http://127.0.0.1:$PORT/rest/api/2/myself"; }
check "myself answers with the token" myself fake-token
refused() { ! myself wrong; }
check "API refuses a bad token" refused
n="$(jira_search "$(jira_view_jql current)" key 50 | jq -r '.issues | length')"
check "current view returns tickets" test "${n:-0}" -gt 0

# --- scripts ---
out="$("$ROOT/scripts/jira-counts.sh")"
check "counters look like '🎯 N ⏳ M'" bash -c "[[ '$out' =~ ^🎯\ [0-9]+\ ⏳\ [0-9]+$ ]]"
prev="$("$ROOT/scripts/jira-preview.sh" DEMO-101)"
check "preview shows the summary" has "$prev" "Certificate renewal"

# --- TPM entry point, in an isolated tmux server ---
tmux -f /dev/null new-session -d -s t
mkdir -p "$T/plugin dir" && cp -r "$ROOT/scripts" "$ROOT/tmux" "$ROOT/config" "$ROOT/tmux-jira-views.tmux" "$T/plugin dir/"
tmux set-option -g @jira-views-key-current C-g
tmux run-shell "'$T/plugin dir/tmux-jira-views.tmux'"
keys="$(tmux list-keys)"
check "entry point binds the configured key" has "$keys" "prefix       C-g"
check "entry point binds the other views" has "$keys" "jira-list.sh waiting"
check "paths with spaces are escaped" has "$keys" 'plugin\\ dir'
check "entry point creates the config" test -f "$XDG_CONFIG_HOME/tmux-jira-views/config"
check "counters added to status-right" has "$(tmux show -gv status-right)" "jira-counts.sh"
tmux run-shell "'$T/plugin dir/tmux-jira-views.tmux'"
check "reloading does not duplicate the counters" test "$(tmux show -gv status-right | grep -o 'jira-counts.sh' | wc -l)" -eq 1

# manual status mode (own isolated server): the module is linked but the bar is left alone
manual_mode() (
  export TMUX_TMPDIR="$T/tmux2"; mkdir -p "$TMUX_TMPDIR" "$T/plugins/catppuccin-tmux/custom"
  tmux -f /dev/null new-session -d -s m
  tmux set-option -g @jira-views-status manual
  tmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$T/plugins"
  tmux run-shell "'$T/plugin dir/tmux-jira-views.tmux'"
)
manual_mode
status_untouched() { [[ "$(TMUX_TMPDIR="$T/tmux2" tmux show -gv status-right)" != *jira-counts.sh* ]]; }
modules_untouched() { [[ -z "$(TMUX_TMPDIR="$T/tmux2" tmux show -gqv @catppuccin_status_modules_right)" ]]; }
check "manual mode links the catppuccin module" test -L "$T/plugins/catppuccin-tmux/custom/jira_counts.sh"
check "manual mode leaves the status bar alone" status_untouched
check "manual mode does not touch the catppuccin modules" modules_untouched
TMUX_TMPDIR="$T/tmux2" tmux kill-server 2>/dev/null

# copy hook (clipboard tools are stubbed: never touch the real clipboard)
mkdir -p "$T/stubs"
for c in wl-copy xclip pbcopy; do printf '#!/bin/sh\ncat >"%s"\n' "$T/clip.out" >"$T/stubs/$c"; chmod +x "$T/stubs/$c"; done
cp "$TMUX_JIRA_VIEWS_CONFIG" "$T/config-hook"
echo 'JIRA_COPY_HOOK='"'"'printf "%s" "$1" >"$HOOK_OUT"'"'" >>"$T/config-hook"
PATH="$T/stubs:$PATH" HOOK_OUT="$T/hook.out" TMUX_JIRA_VIEWS_CONFIG="$T/config-hook" "$ROOT/scripts/jira-copy-key.sh" DEMO-101 </dev/null
check "the key is copied to the clipboard" test "$(cat "$T/clip.out" 2>/dev/null)" = "DEMO-101"
check "JIRA_COPY_HOOK receives the key" test "$(cat "$T/hook.out" 2>/dev/null)" = "DEMO-101"

# --- install.sh ---
printf 'run %s\n' "'~/.tmux/plugins/tpm/tpm'" >"$T/tmux.conf"
check "install.sh installs" "$ROOT/install.sh" --no-reload --tmux-conf "$T/tmux.conf"
check "install.sh adds the hook once" test "$(grep -c '>>> tmux-jira-views >>>' "$T/tmux.conf")" -eq 1
check "hook comes before the TPM run line" test "$(grep -n 'tmux-jira-views.tmux' "$T/tmux.conf" | cut -d: -f1)" -lt "$(grep -n 'tpm/tpm' "$T/tmux.conf" | cut -d: -f1)"
check "install.sh is idempotent" "$ROOT/install.sh" --no-reload --tmux-conf "$T/tmux.conf"
check "still a single hook" test "$(grep -c '>>> tmux-jira-views >>>' "$T/tmux.conf")" -eq 1
check "install.sh --uninstall" "$ROOT/install.sh" --uninstall --tmux-conf "$T/tmux.conf"
check "uninstall removes the hook" test "$(grep -c 'tmux-jira-views' "$T/tmux.conf")" -eq 0

echo; echo "$((total - fail))/$total passed"
exit $((fail > 0))
