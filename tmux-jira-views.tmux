#!/usr/bin/env bash
# tmux-jira-views: TPM entry point (also run by install.sh).
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QDIR="$(printf %q "$DIR")"   # shell-escaped, for commands run by tmux
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-jira-views"

opt() { local v; v="$(tmux show-option -gqv "$1")"; echo "${v:-$2}"; }

chmod +x "$DIR"/scripts/*.sh
tmux set-option -g @jira-views-dir "$DIR"

if [[ ! -f "$CONF_DIR/config" && ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/tmux-jira/config" ]]; then
  install -D -m 0600 "$DIR/config/config.example" "$CONF_DIR/config"
  tmux display-message "tmux-jira-views: created $CONF_DIR/config, set JIRA_URL and your token"
fi

w="$(opt @jira-views-width 90%)"
h="$(opt @jira-views-height 80%)"
popup() { tmux bind-key "$1" display-popup -E -w "$w" -h "$h" "$QDIR/scripts/$2"; }

popup "$(opt @jira-views-key-current   C-j)" "jira-list.sh current"
popup "$(opt @jira-views-key-waiting   C-w)" "jira-list.sh waiting"
popup "$(opt @jira-views-key-all       C-a)" "jira-list.sh all"
popup "$(opt @jira-views-key-watching  C-r)" "jira-list.sh watching"
popup "$(opt @jira-views-key-involved  C-i)" "jira-list.sh involved"
popup "$(opt @jira-views-key-yesterday C-y)" "jira-yesterday.sh"
tmux bind-key "$(opt @jira-views-key-refresh C-u)" \
  run-shell -b "$QDIR/scripts/jira-counts.sh --refresh >/dev/null" \\\; display-message "Jira counts updating..."

# Status bar counters. The catppuccin module (jira_counts) is linked whenever catppuccin-tmux is installed.
# @jira-views-status: "auto" (default) adds the counters to the catppuccin modules or to the plain status-right,
# "manual" leaves the status bar alone (use the jira_counts module yourself).
# With catppuccin, declare this plugin before it in tmux.conf.
CATP="${TMUX_PLUGIN_MANAGER_PATH:-$HOME/.tmux/plugins}/catppuccin-tmux/custom"
[[ -d "$CATP" ]] && ln -sf "$DIR/tmux/catppuccin-jira_counts.sh" "$CATP/jira_counts.sh"
[[ "$(opt @jira-views-status auto)" == auto ]] || exit 0
if [[ -d "$CATP" ]]; then
  mods="$(tmux show-option -gqv @catppuccin_status_modules_right)"
  [[ "$mods" == *jira_counts* ]] || tmux set-option -g @catppuccin_status_modules_right "${mods/date_time/jira_counts date_time}"
elif [[ "$(tmux show-option -gqv status-right)" != *jira-counts.sh* ]]; then
  tmux set-option -ag status-right " #($QDIR/scripts/jira-counts.sh) "
fi
