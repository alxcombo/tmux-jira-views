# tmux-jira-views

Your Jira tickets one keystroke away in tmux: fuzzy-searchable popups with a live ticket preview, plus ticket counters in the status bar.

![Popups with live preview, search and the status-bar counters](docs/views.gif)

## Keys

After the tmux prefix:

| Key | View |
|---|---|
| `C-j` | **current**: assigned to me, unresolved, not "waiting" |
| `C-w` | **waiting**: assigned to me, labelled `waiting` |
| `C-a` | **all** tickets assigned to me |
| `Tab` | **involved**: tickets I used to own |
| `C-r` | **watching**: reported or watched by me |
| `C-y` | **yesterday**: what I did on the last working day (status / comment / label changes) |
| `C-u` | refresh the status bar counters |

In a popup: type to search · `Enter` opens the ticket in the browser · `Ctrl+Y` copies its key · `PgUp`/`PgDn` scroll the preview · `Ctrl+D` runs your own detail command (optional).
The status bar shows `🎯 <current> ⏳ <waiting>` (cached).

## Requirements

`tmux` ≥ 3.2, `fzf`, `jq`, `curl`, and a Jira **Server / Data Center** [Personal Access Token](https://confluence.atlassian.com/enterprise/using-personal-access-tokens-1026032365.html).
Optional: `wl-copy` / `xclip` / `pbcopy` for `Ctrl+Y`, and a secret manager such as `pass`.

## Install

With [TPM](https://github.com/tmux-plugins/tpm):

```tmux
# ~/.tmux.conf (before catppuccin-tmux, if you use it)
set -g @plugin 'alxcombo/tmux-jira-views'
```

Press `prefix + I`, then edit `~/.config/tmux-jira-views/config` (created on first load): set `JIRA_URL` and your token, and reload tmux.
Update with `prefix + U`; pin a release with `'alxcombo/tmux-jira-views#v0.1.1'`.

Without TPM: `git clone https://github.com/alxcombo/tmux-jira-views && cd tmux-jira-views && ./install.sh` (`--deps` installs the requirements, `--uninstall` removes everything but your config).

## Configuration

`~/.config/tmux-jira-views/config` is a bash file (see [`config/config.example`](config/config.example)):

| Variable | Purpose |
|---|---|
| `JIRA_URL` | Base URL of your Jira (required) |
| `JIRA_PERSONAL_TOKEN` (env) or `JIRA_TOKEN_CMD` | The token, or a command that prints it (`pass show …`) |
| `JIRA_PROXY` | Used only when Jira isn't directly reachable |
| `JIRA_WAITING_LABEL` | Label that splits *current* from *waiting* (default `waiting`) |
| `JIRA_EXCLUDED_STATUSES` | Statuses hidden from current/waiting |
| `JIRA_DETAIL_CMD` | Command bound to `Ctrl+D` (receives the key) |
| `JIRA_COPY_HOOK` | Bash snippet run after `Ctrl+Y` (`$1` is the key), e.g. a notification |
| `JIRA_JQL_<VIEW>` | Override a view's JQL, or add a view (`jira-list.sh <view>`) |

Tmux options, set before the plugin is loaded (all optional):

| Option | Default |
|---|---|
| `@jira-views-key-current`, `-waiting`, `-all`, `-watching`, `-involved`, `-yesterday`, `-refresh` | `C-j`, `C-w`, `C-a`, `C-r`, `C-i`, `C-y`, `C-u` |
| `@jira-views-width`, `@jira-views-height` | `90%`, `80%` |
| `@jira-views-status` | `auto`; `manual` leaves the status bar to you (see below) |

### catppuccin-tmux

With [catppuccin-tmux](https://github.com/omerxx/catppuccin-tmux), the plugin links a `jira_counts` module and, in `auto` mode, adds it before `date_time`. Without catppuccin, the counters are appended to `status-right`.
To place the module yourself, set `@jira-views-status "manual"` and add `jira_counts` to `@catppuccin_status_modules_right`.

### Your own view

```bash
# in the config
JIRA_JQL_MYTEAM='project = ABC AND resolution = Unresolved ORDER BY updated DESC'
```
```tmux
bind-key C-t display-popup -E -w 90% -h 80% "#{@jira-views-dir}/scripts/jira-list.sh myteam"
```

## Try it without a Jira

[`fake-jira/`](fake-jira) is a small fake Jira API (Python, no dependency) with demo tickets for every view; `demo/start.sh` opens an isolated tmux with the plugin and the fake Jira.

## Development

`make test`, `make lint` (shellcheck), `make secrets` (gitleaks), `make demo` (re-records the GIF with [vhs](https://github.com/charmbracelet/vhs)). A Terraform test VM is in [`vm/`](vm).
Not supported yet: Jira Cloud (different auth and API).

## License

[MIT](LICENSE)
