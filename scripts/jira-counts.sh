#!/usr/bin/env bash
# Status-bar counters: "<current> <waiting>". Cached (JIRA_COUNTS_CACHE_TTL seconds).
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh" 2>/dev/null || exit 0
CACHE="${TMPDIR:-/tmp}/tmux-jira-views-counts-$(id -u)"

if [[ "$1" == "--refresh" ]]; then rm -f "$CACHE"; fi
if [[ -f "$CACHE" ]] && (( $(date +%s) - $(stat -c %Y "$CACHE" 2>/dev/null || stat -f %m "$CACHE") < JIRA_COUNTS_CACHE_TTL )); then
  cat "$CACHE"; exit 0
fi
[[ -n "$JIRA_TOKEN" ]] || { echo "🎫 ?"; exit 0; }

count() { jira_search "$(jira_view_jql "$1")" key 0 | jq -r '.total // "?"'; }
out="🎯 $(JIRA_TIMEOUT=3 count current) ⏳ $(JIRA_TIMEOUT=3 count waiting)"
echo "$out" | tee "$CACHE"
