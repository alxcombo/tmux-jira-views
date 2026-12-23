#!/usr/bin/env bash
# Dev loop: copy the local working tree over the plugin installed by TPM in the VM.
# Usage: ./push.sh [--install]   (--install reloads tmux)
set -euo pipefail
cd "$(dirname "$0")"
IP="$(terraform output -raw ip)"
USER_="$(terraform output -raw user 2>/dev/null || echo tester)"
KEY="${SSH_KEY:-$HOME/.ssh/id_rsa}"
SSH=(ssh -o StrictHostKeyChecking=accept-new -i "$KEY" "$USER_@$IP")

ssh-keygen -R "$IP" >/dev/null 2>&1 || true   # the VM is recreated often
# The VM installs the plugin from GitHub (TPM). This overwrites that checkout with the local working tree.
tar czf - -C .. --exclude=.git --exclude=vm . | "${SSH[@]}" 'rm -rf ~/.tmux/plugins/tmux-jira-views && mkdir -p ~/.tmux/plugins/tmux-jira-views && tar xzf - -C ~/.tmux/plugins/tmux-jira-views'
echo "Pushed to $USER_@$IP:~/.tmux/plugins/tmux-jira-views"
if [[ "${1:-}" == "--install" ]]; then
  "${SSH[@]}" 'tmux source-file ~/.tmux.conf 2>/dev/null || true'
fi
