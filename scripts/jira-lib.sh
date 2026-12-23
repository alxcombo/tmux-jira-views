#!/usr/bin/env bash
# shellcheck disable=SC2034  # defaults below are used by the scripts that source this library
# Shared helpers: config loading, auth, optional proxy, API calls, clipboard.

TMUX_JIRA_VIEWS_CONFIG="${TMUX_JIRA_VIEWS_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/tmux-jira-views/config}"
# Before the rename the config lived in ~/.config/tmux-jira: keep reading it if it is the only one
_legacy_config="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-jira/config"
[[ -f "$TMUX_JIRA_VIEWS_CONFIG" || ! -f "$_legacy_config" ]] || TMUX_JIRA_VIEWS_CONFIG="$_legacy_config"
TMUX_JIRA_VIEWS_SCRIPTS="${TMUX_JIRA_VIEWS_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"

# Defaults (overridable in the config file)
JIRA_URL=""
JIRA_TOKEN_CMD=""
JIRA_PROXY=""
JIRA_DETAIL_CMD=""
JIRA_COPY_HOOK=""
JIRA_WAITING_LABEL="waiting"
JIRA_EXCLUDED_STATUSES=""
JIRA_MAX_RESULTS=50
JIRA_COUNTS_CACHE_TTL=300
JIRA_VIEWS="current waiting all involved watching"

# shellcheck disable=SC1090
[[ -f "$TMUX_JIRA_VIEWS_CONFIG" ]] && source "$TMUX_JIRA_VIEWS_CONFIG"

jira_die() { echo "tmux-jira-views: $*" >&2; read -r -n 1 -t 5 -p "(press a key)" _ 2>/dev/null; exit 1; }

[[ -n "$JIRA_URL" ]] || jira_die "JIRA_URL not set (see $TMUX_JIRA_VIEWS_CONFIG)"

JIRA_TOKEN="${JIRA_PERSONAL_TOKEN:-}"
[[ -z "$JIRA_TOKEN" && -n "$JIRA_TOKEN_CMD" ]] && JIRA_TOKEN="$(eval "$JIRA_TOKEN_CMD" 2>/dev/null)"

# Use the proxy only when Jira is not directly reachable (e.g. VPN vs office network)
JIRA_PROXY_ARGS=()
if [[ -n "$JIRA_PROXY" ]] && ! curl -s --max-time 2 -o /dev/null "$JIRA_URL"; then
  JIRA_PROXY_ARGS=(-x "$JIRA_PROXY")
fi

# jira_api <path-with-query> [curl args...]
jira_api() {
  local path="$1"; shift
  curl -s "${JIRA_PROXY_ARGS[@]}" --max-time "${JIRA_TIMEOUT:-25}" \
    -H "Authorization: Bearer $JIRA_TOKEN" -H "Content-Type: application/json" \
    "$@" "$JIRA_URL/rest/api/2/$path"
}

# jira_search <jql> <fields> <max>   -> raw JSON
jira_search() {
  jira_api "search?jql=$(jq -rn --arg q "$1" '$q|@uri')&fields=$2&maxResults=$3"
}

# JQL fragment: "AND status not in (...)" built from JIRA_EXCLUDED_STATUSES (comma-separated)
jira_exclude_clause() {
  [[ -z "$JIRA_EXCLUDED_STATUSES" ]] && return
  local list; list=$(printf '%s' "$JIRA_EXCLUDED_STATUSES" | awk -F, '{for(i=1;i<=NF;i++){gsub(/^ +| +$/,"",$i);printf "%s\"%s\"",(i>1?",":""),$i}}')
  printf ' AND status not in (%s)' "$list"
}

# Built-in JQL per view. Override with JIRA_JQL_<VIEW> in the config.
jira_view_jql() {
  local v="$1" var="JIRA_JQL_${1^^}" ex w="$JIRA_WAITING_LABEL"
  ex="$(jira_exclude_clause)"
  if [[ -n "${!var:-}" ]]; then printf '%s' "${!var}"; return; fi
  case "$v" in
    current)  printf 'assignee = currentUser() AND resolution = Unresolved AND (labels is EMPTY OR labels not in (%s))%s ORDER BY updated DESC' "$w" "$ex" ;;
    waiting)  printf 'assignee = currentUser() AND resolution = Unresolved AND labels = %s%s ORDER BY updated DESC' "$w" "$ex" ;;
    all)      printf 'assignee = currentUser() ORDER BY updated DESC' ;;
    involved) printf 'assignee was currentUser() AND assignee != currentUser() AND resolution = Unresolved ORDER BY updated DESC' ;;
    watching) printf 'reporter = currentUser() OR watcher = currentUser() ORDER BY updated DESC' ;;
    *) return 1 ;;
  esac
}

jira_copy() {
  if   command -v wl-copy >/dev/null && [[ -n "${WAYLAND_DISPLAY:-}" ]]; then wl-copy
  elif command -v xclip   >/dev/null; then xclip -selection clipboard
  elif command -v pbcopy  >/dev/null; then pbcopy
  else cat >/dev/null; fi
}

jira_open_cmd() { command -v xdg-open >/dev/null && echo xdg-open || echo open; }

# fzf with the common bindings. Reads rows on stdin, key must be the first column.
jira_fzf() {
  local header="$1"; shift
  local opener; opener="$(jira_open_cmd)"
  local detail_bind=()
  [[ -n "$JIRA_DETAIL_CMD" ]] && detail_bind=(--bind "ctrl-d:become($JIRA_DETAIL_CMD {1})") && header+=" | Ctrl+D=Detail"
  fzf --reverse --ansi \
    --header="$header | Enter=Open | Ctrl+Y=Yank" \
    --preview "$TMUX_JIRA_VIEWS_SCRIPTS/jira-preview.sh {1}" \
    --preview-window=right:60%:wrap \
    --bind "enter:execute-silent($opener $JIRA_URL/browse/{1})" \
    --bind "ctrl-y:execute-silent($TMUX_JIRA_VIEWS_SCRIPTS/jira-copy-key.sh {1})+abort" \
    --bind "pgdn:preview-page-down" --bind "pgup:preview-page-up" \
    "${detail_bind[@]}" "$@"
}
