# fake-jira

A tiny fake **Jira Server/Data Center** REST API (Python stdlib only) to try tmux-jira-views
without a real Jira. It serves `GET /rest/api/2/{search,issue/KEY,myself}` and `GET /browse/KEY`
from `tickets.json` (dates are relative to the start time).

```bash
python3 server.py --port 8080                  # token: fake-token (FAKE_JIRA_TOKEN to change)
```
```bash
# ~/.config/tmux-jira-views/config
JIRA_URL="http://localhost:8080"
JIRA_TOKEN_CMD="echo fake-token"
JIRA_EXCLUDED_STATUSES="Waiting for customer, Awaiting approval"
```

JQL is not parsed: each tmux-jira-views view is recognised by markers, so custom JQL overrides are not supported.
The seed data (27 tickets, ~110 comments, with changelogs) covers every view (current, waiting, all, involved, watching, yesterday) plus tickets hidden by status. Some tickets have long descriptions and comments to exercise the preview truncation.
Restart the server to refresh the relative dates.
