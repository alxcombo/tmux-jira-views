#!/usr/bin/env bash
# My activity on the last working day: status changes [S], comments [C], label changes [L].
# Monday/Sunday -> Friday, otherwise -> previous day.
# Note: comment detection uses issueFunction (ScriptRunner plugin); without it, [C] stays empty.
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh"
[[ -n "$JIRA_TOKEN" ]] || jira_die "no token (JIRA_PERSONAL_TOKEN or JIRA_TOKEN_CMD)"
# shellcheck disable=SC2034  # read by jira_api in jira-lib.sh
JIRA_TIMEOUT=25

ME=$(jira_api myself | jq -r '.name')
case "$(date +%u)" in 1) back=3 ;; 7) back=2 ;; *) back=1 ;; esac
START=$(date -d "-$back days" +%Y-%m-%d)
END=$(date -d "-$((back - 1)) days" +%Y-%m-%d)

keys() { jira_search "$1" key 100 | jq -r '.issues[]?.key'; }

STATUS_KEYS=$(keys "status changed by currentUser() after \"$START\" before \"$END\"")
COMMENT_KEYS=$(keys "issueFunction in commented(\"by currentUser() after $START before $END\")")

# Labels are not queryable in JQL: inspect the changelog of candidate tickets
LABEL_KEYS=""
while IFS= read -r key; do
  [[ -z "$key" ]] && continue
  n=$(jira_api "issue/$key?expand=changelog&fields=key" | jq -r --arg me "$ME" --arg day "$START" '
      [.changelog.histories[]? | select(.author.name == $me)
       | select((.created | split("T")[0]) == $day)
       | .items[]? | select(.field == "labels")] | length')
  [[ "$n" =~ ^[0-9]+$ && "$n" -gt 0 ]] && LABEL_KEYS+="$key"$'\n'
done <<<"$(keys "(assignee = currentUser() OR reporter = currentUser()) AND updated >= \"$START\" AND updated < \"$END\"")"

ALL_KEYS=$(printf '%s\n%s\n%s\n' "$STATUS_KEYS" "$COMMENT_KEYS" "$LABEL_KEYS" | grep -v '^$' | sort -u)
if [[ -z "$ALL_KEYS" ]]; then
  echo "No activity on $START (last working day)."; read -r -n 1 -p "Press a key..."; exit 0
fi

ROWS=""
while IFS= read -r key; do
  grep -qx "$key" <<<"$STATUS_KEYS"  && s=S || s=" "
  grep -qx "$key" <<<"$COMMENT_KEYS" && c=C || c=" "
  grep -qx "$key" <<<"$LABEL_KEYS"   && l=L || l=" "
  meta=$(jira_api "issue/$key?fields=summary,status" | jq -r '"\(.fields.status.name) | \(.fields.summary)"')
  ROWS+="$key | [$s$c$l] | $meta"$'\n'
done <<<"$ALL_KEYS"

echo -n "$ROWS" | jira_fzf "Activity on $START | [S]tatus [C]omment [L]abels"
