#!/usr/bin/env zsh

# Create a temporary history file
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history with multi-line command
print -S 'echo "line 1'
print -S 'line 2"'
print -S "ls -la"
print -S "dummy"

zle() { : }

# Source the plugin
source ./fuzzy-history.plugin.zsh

test_multiline() {
    print "Testing multi-line history..."
    LBUFFER="echo"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    
    _zsh_fuzzy_history_pre_redraw
    
    print "Matches count: ${#_ZSH_FUZZY_HISTORY_MATCHES}"

    # Navigate down to select it
    _zsh_fuzzy_history_down
    _zsh_fuzzy_history_pre_redraw
    
    print "POSTDISPLAY when multi-line is selected:"
    print -r -- "$POSTDISPLAY"
}

# Run tests
test_multiline

# Cleanup
rm "$HISTFILE"
