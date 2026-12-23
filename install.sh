#!/usr/bin/env bash
# tmux-jira-views installer for setups without TPM (with TPM: set -g @plugin 'alxcombo/tmux-jira-views'). Idempotent; never overwrites an existing config.
# Usage: ./install.sh [--link] [--deps] [--uninstall] [--no-reload] [--tmux-conf FILE]
#   --link        symlink scripts to this checkout (dev mode) instead of copying
#   --deps        install missing dependencies (apt or brew, may ask for sudo)
#   --uninstall   remove installed files and the tmux.conf hook (config is kept)
#   --no-reload   do not source the tmux config into a running server
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-jira-views"
TMUX_CONF="$HOME/.tmux.conf"
[[ -f "$TMUX_CONF" ]] || { [[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf" ]] && TMUX_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"; }
MARK_BEGIN="# >>> tmux-jira-views >>>"; MARK_END="# <<< tmux-jira-views <<<"
LINK=0; DEPS=0; UNINSTALL=0; RELOAD=1

while (($#)); do
  case "$1" in
    --link) LINK=1 ;; --no-reload) RELOAD=0 ;; --deps) DEPS=1 ;; --uninstall) UNINSTALL=1 ;;
    --tmux-conf) TMUX_CONF="$2"; shift ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac; shift
done

say() { printf '\033[1;35m==>\033[0m %s\n' "$*"; }

if ((UNINSTALL)); then
  rm -rf "$DEST/plugin" "$DEST/scripts" "$DEST/jira.tmux.conf" "$DEST/catppuccin-jira_counts.sh"
  rm -f "${TMUX_PLUGIN_MANAGER_PATH:-$HOME/.tmux/plugins}/catppuccin-tmux/custom/jira_counts.sh"
  if [[ -f "$TMUX_CONF" ]]; then sed -i -e "/$MARK_BEGIN/,/$MARK_END/d" -e '/# >>> tmux-jira >>>/,/# <<< tmux-jira <<</d' "$TMUX_CONF"; fi
  say "Removed. Your config ($DEST/config) was kept."
  exit 0
fi

# 1. Dependencies
missing=()
for c in tmux fzf jq curl; do command -v "$c" >/dev/null || missing+=("$c"); done
if ((${#missing[@]})); then
  if ((DEPS)); then
    say "Installing: ${missing[*]}"
    if   command -v apt-get >/dev/null; then sudo apt-get update -qq && sudo apt-get install -y "${missing[@]}"
    elif command -v brew    >/dev/null; then brew install "${missing[@]}"
    else echo "No supported package manager; install: ${missing[*]}" >&2; exit 1; fi
  else
    echo "Missing dependencies: ${missing[*]} (re-run with --deps to install them)" >&2; exit 1
  fi
fi
tmux_ver=$(tmux -V | grep -oE '[0-9]+\.[0-9]+' | head -1)
[[ "$(printf '3.2\n%s\n' "$tmux_ver" | sort -V | head -1)" == "3.2" ]] || { echo "tmux >= 3.2 required (found $tmux_ver)" >&2; exit 1; }

# 2. Plugin files: run from this checkout (--link) or from a copy in $DEST/plugin
if ((LINK)); then PLUGIN="$SRC"; else
  say "Installing to $DEST/plugin"
  rm -rf "$DEST/plugin"; mkdir -p "$DEST/plugin"
  cp -r "$SRC/scripts" "$SRC/tmux" "$SRC/config" "$SRC/tmux-jira-views.tmux" "$DEST/plugin/"
  PLUGIN="$DEST/plugin"
fi
chmod +x "$PLUGIN"/tmux-jira-views.tmux "$PLUGIN"/scripts/*.sh

# 3. Config (kept if present)
if [[ -f "$DEST/config" ]]; then
  say "Config already present, left untouched"
else
  cp "$SRC/config/config.example" "$DEST/config"; chmod 600 "$DEST/config"
  say "Created $DEST/config  -> edit JIRA_URL and the token settings"
fi

# 4. tmux.conf hook
touch "$TMUX_CONF"
if grep -qF "$MARK_BEGIN" "$TMUX_CONF"; then
  say "tmux hook already present in $TMUX_CONF"
else
  hook="run-shell $PLUGIN/tmux-jira-views.tmux"
  block="$MARK_BEGIN\n$hook\n$MARK_END"
  # must come before a TPM 'run' line if there is one
  if grep -q "tpm/tpm" "$TMUX_CONF"; then
    sed -i "0,/^run.*tpm\/tpm/s||$block\n&|" "$TMUX_CONF"
  else
    printf '\n%b\n' "$block" >> "$TMUX_CONF"
  fi
  say "Hook added to $TMUX_CONF"
fi

# 5. Reload if a server is running
if ((RELOAD)) && tmux info >/dev/null 2>&1; then tmux source-file "$TMUX_CONF" && say "tmux reloaded"; fi

cat <<MSG

Done. Next:
  1. Edit $DEST/config (JIRA_URL + token)
  2. In tmux: prefix + C-j (current tickets), see README for other keys
MSG
