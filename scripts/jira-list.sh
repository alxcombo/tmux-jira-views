#!/usr/bin/env bash
# Usage: jira-list.sh <view>   (current|waiting|all|involved|watching|custom names from config)
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh"
view="${1:-current}"
[[ -n "$JIRA_TOKEN" ]] || jira_die "no token (JIRA_PERSONAL_TOKEN or JIRA_TOKEN_CMD)"
jql="$(jira_view_jql "$view")" || jira_die "unknown view '$view'"

jira_search "$jql" "key,summary,status" "$JIRA_MAX_RESULTS" \
  | jq -r '.issues[]? | "\(.key) | \(.fields.status.name) | \(.fields.summary)"' \
  | jira_fzf "${view^} tickets"
