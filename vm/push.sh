#!/usr/bin/env bash
# Copy the repo into the test VM and optionally (re)install it as a TPM plugin.
# Usage: ./push.sh [--install]
set -euo pipefail
cd "$(dirname "$0")"
IP="$(terraform output -raw ip)"
USER_="$(terraform output -raw user 2>/dev/null || echo tester)"
KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
SSH=(ssh -o StrictHostKeyChecking=accept-new -i "$KEY" "$USER_@$IP")

ssh-keygen -R "$IP" >/dev/null 2>&1 || true   # the VM is recreated often
# TPM clones a git repo: build a throw-away one from the working tree (uncommitted changes included)
tar czf - -C .. --exclude=.git --exclude=vm . | "${SSH[@]}" 'rm -rf ~/tmux-jira-views-src && mkdir ~/tmux-jira-views-src && tar xzf - -C ~/tmux-jira-views-src && cd ~/tmux-jira-views-src && git init -q && git add -A && git -c user.name=vm -c user.email=vm@localhost commit -qm snapshot'
echo "Pushed to $USER_@$IP:~/tmux-jira-views-src"
# --install: (re)install the plugin through TPM and reload tmux
if [[ "${1:-}" == "--install" ]]; then
  "${SSH[@]}" 'rm -rf ~/.tmux/plugins/tmux-jira-views-src; ~/.tmux/plugins/tpm/bin/install_plugins; tmux source-file ~/.tmux.conf 2>/dev/null || true'
fi
