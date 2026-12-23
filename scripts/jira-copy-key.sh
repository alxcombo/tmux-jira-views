#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh"
printf '%s' "${1:?ticket key required}" | jira_copy
