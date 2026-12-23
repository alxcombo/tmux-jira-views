# Records docs/views.gif. Usage: make demo
# Captions: hidden `tmux set -g @cap` commands, displayed at the bottom by demo/tmux.conf.
Output docs/views.gif

Set Shell "bash"
Set FontFamily "JetBrainsMono Nerd Font Mono"
Set FontSize 17
Set Width 1600
Set Height 900
Set Padding 16
Set Theme "Catppuccin Mocha"
Set Framerate 12
Set TypingSpeed 90ms

Hide
Type "demo/start.sh" Enter
Sleep 2s
Type "tmux set -g @cap 'tmux-jira-views: your Jira tickets in tmux popups' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 2s

# current tickets
Hide
Type "tmux set -g @cap 'Prefix + Ctrl+j  |  my current tickets  |  type to search, PgDn scrolls the preview' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 800ms
Ctrl+Q
Ctrl+J
Sleep 1.5s
Down
Sleep 700ms
Down
Sleep 700ms
Down
Sleep 1s
Type "gateway"
Sleep 1.5s
PageDown
Sleep 1.2s
PageDown
Sleep 1.8s
Escape
Sleep 700ms

# waiting
Hide
Type "tmux set -g @cap 'Prefix + Ctrl+w  |  tickets I am waiting on someone for' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 800ms
Ctrl+Q
Ctrl+W
Sleep 2s
Down
Sleep 1.5s
Escape
Sleep 700ms

# involved
Hide
Type "tmux set -g @cap 'Prefix + Tab  |  tickets I handed over to someone else' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 800ms
Ctrl+Q
Tab
Sleep 2s
Escape
Sleep 700ms

# yesterday
Hide
Type "tmux set -g @cap 'Prefix + Ctrl+y  |  what I did on the last working day: [S]tatus [C]omment [L]abel' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 800ms
Ctrl+Q
Ctrl+Y
Sleep 2.5s
Escape
Sleep 700ms

# counters
Hide
Type "tmux set -g @cap 'Status bar counters: current tickets and waiting tickets (Prefix + Ctrl+u refreshes)' ; tmux refresh-client -S" Enter
Type "clear" Enter
Sleep 700ms
Show
Sleep 3s
