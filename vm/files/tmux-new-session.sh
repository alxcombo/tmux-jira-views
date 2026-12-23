#!/bin/bash

echo -n "Session name: "
read name

if [[ -z "$name" ]]; then
    echo "Cancelled"
    exit 0
fi

if tmux has-session -t "$name" 2>/dev/null; then
    tmux switch-client -t "$name"
else
    tmux new-session -d -s "$name" -n "Kiro" && \
        tmux new-window -d -t "$name":2 -n "Obsidian" "zsh -ic 'z vault-obsidian && nvim-lazy .'" && \
        tmux select-window -t "$name":1 && \
        tmux switch-client -t "$name"
fi
