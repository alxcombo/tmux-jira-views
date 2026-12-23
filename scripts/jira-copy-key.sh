#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh"
key="${1:?ticket key required}"
printf '%s' "$key" | jira_copy
# Optional: JIRA_COPY_HOOK is a bash snippet run after the copy, with the key as $1
[[ -z "$JIRA_COPY_HOOK" ]] || bash -c "$JIRA_COPY_HOOK" _ "$key" || true
