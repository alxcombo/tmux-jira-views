# tmux-jira-views

Your Jira tickets one keystroke away in tmux: fuzzy-searchable popups with a live ticket preview, plus ticket counters in the status bar.

![Popups with live preview, search and the status-bar counters](docs/views.gif)

## Features

| Key (after prefix) | View |
|---|---|
| `C-j` | **current**: assigned to me, unresolved, not "waiting" |
| `C-w` | **waiting**: assigned to me, labelled `waiting` |
| `C-a` | **all** tickets assigned to me |
| `C-i` | **involved**: tickets I used to own |
| `C-r` | **watching**: reported or watched by me |
| `C-y` | **yesterday**: what I did on the last working day (status / comment / label changes) |
| `C-u` | update status bar counters |

Inside a popup: `Enter` open in browser · `Ctrl+Y` copy key · `Ctrl+D` custom detail command (optional) · `PgUp/PgDn` scroll preview.

Status bar: `🎯 <current> ⏳ <waiting>`, cached.

Every view is just a JQL query, so you can override them or add your own in the config.

## Requirements

`tmux` ≥ 3.2 (popups), `fzf`, `jq`, `curl`, and a Jira **Server / Data Center** [Personal Access Token](https://confluence.atlassian.com/enterprise/using-personal-access-tokens-1026032365.html) (Bearer auth).
Optional: `wl-copy` / `xclip` / `pbcopy` (clipboard), a secret manager such as `pass`.

## Install

### With [TPM](https://github.com/tmux-plugins/tpm) (recommended)

```tmux
# ~/.tmux.conf  (declare it before catppuccin-tmux if you use it)
set -g @plugin 'alxcombo/tmux-jira-views'
```

Then `prefix + I`. A `~/.config/tmux-jira-views/config` is created on first load: set `JIRA_URL` and your token, then reload tmux.
Update with `prefix + U`. To pin a release: `set -g @plugin 'alxcombo/tmux-jira-views#v0.1.0'`.

### Without TPM

```bash
git clone https://github.com/alxcombo/tmux-jira-views && cd tmux-jira-views
./install.sh            # add --deps to install tmux/fzf/jq/curl (apt or brew)
$EDITOR ~/.config/tmux-jira-views/config   # set JIRA_URL and your token
```

The installer is idempotent: it copies the plugin to `~/.config/tmux-jira-views/plugin`, creates the config from the example (never overwrites it), adds a marked `run-shell` block to your tmux.conf (before TPM's `run` line if present) and reloads tmux.
Options: `--link` (use this checkout instead of a copy), `--no-reload`, `--tmux-conf FILE`, `--uninstall` (keeps your config).

### Options

All optional, set in tmux.conf before the plugin is loaded. Keys are used after the prefix.

| Option | Default |
|---|---|
| `@jira-views-key-current` / `-waiting` / `-all` / `-watching` / `-involved` / `-yesterday` | `C-j` / `C-w` / `C-a` / `C-r` / `C-i` / `C-y` |
| `@jira-views-key-refresh` | `C-u` |
| `@jira-views-width` / `@jira-views-height` | `90%` / `80%` |
| `@jira-views-status` | `auto` adds the counters to the status bar; `manual` only links the catppuccin `jira_counts` module and leaves the bar to you |

Note: terminals send `C-i` as `Tab`, so the *involved* binding ends up on `prefix + Tab`.

## Configuration

`~/.config/tmux-jira-views/config` (see [`config/config.example`](config/config.example)). Before the rename the config lived in `~/.config/tmux-jira/config`: it is still read if it is the only one, you can move it when convenient.



| Variable | Purpose |
|---|---|
| `JIRA_URL` | Base URL of your Jira (required) |
| `JIRA_PERSONAL_TOKEN` (env) or `JIRA_TOKEN_CMD` | Token, or a command printing it (`pass show …`) |
| `JIRA_PROXY` | Used only when Jira isn't directly reachable |
| `JIRA_WAITING_LABEL` | Label splitting *current* from *waiting* |
| `JIRA_EXCLUDED_STATUSES` | Statuses hidden from current/waiting |
| `JIRA_DETAIL_CMD` | Command bound to `Ctrl+D` |
| `JIRA_COPY_HOOK` | Bash snippet run after `Ctrl+Y` copies a key (`$1` is the key), e.g. a notification |
| `JIRA_JQL_<VIEW>` | Override or add a view (`jira-list.sh <view>`) |

### Custom view example

```bash
# config
JIRA_JQL_MYTEAM='project = ABC AND resolution = Unresolved ORDER BY updated DESC'
```
```tmux
bind-key C-t display-popup -E -w 90% -h 80% "#{@jira-views-dir}/scripts/jira-list.sh myteam"
```

## catppuccin users

If [catppuccin-tmux](https://github.com/omerxx/catppuccin-tmux) is installed (TPM), the plugin links the
`jira_counts` module into it and the counters are inserted before `date_time` in
`@catppuccin_status_modules_right`. Otherwise they are appended to the plain `status-right`.
Install the plugins first (`prefix + I`), then reload tmux.

## Try it without a Jira

[`fake-jira/`](fake-jira) is a tiny fake Jira REST API (Python, no dependency) with demo tickets for every view:
`python3 fake-jira/server.py --port 8080`, then point `JIRA_URL` at it (see its README).

## Development

`make test` (automated tests against the fake Jira, in an isolated tmux), `make lint` (shellcheck), `make secrets` (gitleaks), `make demo` (re-records `docs/views.gif` with [vhs](https://github.com/charmbracelet/vhs) and `ttyd`; `demo/start.sh` opens the same isolated demo by hand). The Terraform test VM is in [`vm/`](vm).

## Roadmap

- [x] `install.sh`, tested on a clean Ubuntu 24.04 VM (Terraform in `vm/`)
- [ ] Jira Cloud support (basic auth + API v3)
- [ ] Optional "workspace" toggle to enable counters per context

## License

[MIT](LICENSE)
