# Records docs/views.gif. Usage: make demo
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
Type "clear" Enter
Show

Sleep 1s
# current tickets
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
Ctrl+Q
Ctrl+W
Sleep 2s
Down
Sleep 1.5s
Escape
Sleep 700ms

# involved (prefix + Tab)
Ctrl+Q
Tab
Sleep 2s
Escape
Sleep 700ms

# yesterday
Ctrl+Q
Ctrl+Y
Sleep 2.5s
Escape
Sleep 1s
