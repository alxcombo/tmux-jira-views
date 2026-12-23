#!/usr/bin/env bash
# Ticket preview used by fzf: header, description, last change, last 3 comments.
source "$(dirname "${BASH_SOURCE[0]}")/jira-lib.sh"
key="${1:?ticket key required}"

jira_api "issue/$key?fields=summary,description,status,priority,labels,created,updated,comment,parent,subtasks,assignee,issuetype&expand=changelog" \
| jq -r '
  def h: "\u001b[1;35m\(.)\u001b[0m";
  "\("Key:"|h) \(.key)    \("Type:"|h) \(.fields.issuetype.name)    \("Status:"|h) \(.fields.status.name)",
  "\("Summary:"|h) \(.fields.summary)",
  "\("Priority:"|h) \(.fields.priority.name // "None")    \("Assignee:"|h) \(.fields.assignee.displayName // "Unassigned")",
  "\("Labels:"|h) \(.fields.labels | join(", "))",
  "\("Created:"|h) \(.fields.created)    \("Updated:"|h) \(.fields.updated)",
  (if .fields.parent then "\("Parent:"|h) \(.fields.parent.key) - \(.fields.parent.fields.summary)" else empty end),
  (if (.fields.subtasks|length) > 0 then "\("Subtasks:"|h) \(.fields.subtasks | map("\(.key) (\(.fields.status.name))") | join(", "))" else empty end),
  "",
  "\u001b[1;36mDescription:\u001b[0m",
  ((.fields.description // "No description") | split("\n") | .[0:15] | join("\n")),
  (if ((.fields.description // "") | split("\n") | length) > 15 then "\u001b[2m...\u001b[0m" else empty end),
  "",
  "\u001b[1;33mLast Activity:\u001b[0m",
  (if .changelog.histories[0] then
     (.changelog.histories[0] |
       "\u001b[32m▸ Change\u001b[0m (\(.created | split("T")[0])) by \(.author.displayName):",
       (.items[] | "  • \(.field): \(.fromString // "none") → \(.toString // "none")"))
   else empty end),
  "",
  "\u001b[1;33mLast 3 Comments:\u001b[0m",
  (if (.fields.comment.comments|length) > 0 then
     (.fields.comment.comments[-3:][] |
       "", "\u001b[32m▸ Comment\u001b[0m (\(.created)) by \(.author.displayName):",
       (.body | split("\n") | .[0:20] | join("\n")),
       (if (.body | split("\n") | length) > 20 then "\u001b[2m...\u001b[0m" else empty end))
   else "No comments" end)'
