#!/usr/bin/env zsh

# Create a temporary history file
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "ls -la"
print -S "ls /home"
print -S "cd /tmp"
print -S "git status"
print -S "ls -1"
print -S "dummy"

# Set custom configurations before sourcing
ZSH_FUZZY_HISTORY_LIMIT=2
ZSH_FUZZY_HISTORY_HEADER="CUSTOM HEADER"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock some ZLE features that might be missing in non-interactive shell
if (( ! ${+widgets} )); then
    typeset -A widgets
    widgets=(
        [redisplay]="dummy"
        [accept-line]="dummy"
        [up-line-or-history]="dummy"
        [down-line-or-history]="dummy"
    )
fi

# Mock zle command
if ! builtin functions zle >/dev/null 2>&1; then
    zle() {
        : # Do nothing - we check POSTDISPLAY directly
    }
fi

test_config() {
    print "Testing custom configurations..."
    LBUFFER="ls"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    
    # Trigger redraw
    _zsh_fuzzy_history_pre_redraw
    
    print "Matches found count: ${#_ZSH_FUZZY_HISTORY_MATCHES}"
    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq 2 ]]; then
        print "PASS: Respects ZSH_FUZZY_HISTORY_LIMIT=2"
    else
        print "FAIL: Expected 2 matches, found ${#_ZSH_FUZZY_HISTORY_MATCHES}"
        exit 1
    fi

    if [[ "$POSTDISPLAY" == $'\n'"History: "* ]]; then
        print "PASS: Uses dynamic header format"
    else
        print "FAIL: Expected 'History: X/Y' format in POSTDISPLAY"
        exit 1
    fi

    # Navigate down to see marker
    _zsh_fuzzy_history_down
    _zsh_fuzzy_history_pre_redraw

    if [[ "$POSTDISPLAY" == *"ls -1"* ]]; then
        if [[ "$POSTDISPLAY" == *" > ls -1"* ]]; then
            print "PASS: Uses ' >' marker for selected item"
        else
            print "FAIL: Expected ' >' marker for selected item"
            exit 1
        fi
    else
        print "FAIL: 'ls -1' not found in POSTDISPLAY"
        exit 1
    fi
}

# Run tests
test_config

# Cleanup
rm "$HISTFILE"

print "All config tests passed!"
