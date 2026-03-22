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
        if [[ "$1" == "-M" ]]; then
            LAST_MESSAGE="$2"
        fi
    }
fi

test_search() {
    print "Testing search with prefix 'ls'..."
    LBUFFER="ls"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    
    # Debug: Print all history entries
    print "History content:"
    for k in ${(k)history}; do
        print "$k: $history[$k]"
    done

    # Manually trigger the redraw logic
    _zsh_fuzzy_history_pre_redraw
    
    print "Matches found: ${_ZSH_FUZZY_HISTORY_MATCHES[@]}"
    # Expected matches: "ls -1", "ls /home", "ls -la"
    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -ge 3 ]]; then
        print "PASS: Found ${#_ZSH_FUZZY_HISTORY_MATCHES} matches for 'ls'"
    else
        print "FAIL: Expected at least 3 matches, found ${#_ZSH_FUZZY_HISTORY_MATCHES}"
        exit 1
    fi
}

test_navigation() {
    print "Testing navigation..."
    LBUFFER="ls"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _zsh_fuzzy_history_pre_redraw
    
    _zsh_fuzzy_history_down
    print "After Down Arrow: BUFFER='$BUFFER', INDEX=$_ZSH_FUZZY_HISTORY_INDEX"
    # The most recent match should be "ls -1"
    if [[ "$BUFFER" == "ls -1" ]]; then
        print "PASS: Correctly selected most recent match"
    else
        print "FAIL: Expected 'ls -1', got '$BUFFER'"
        exit 1
    fi
}

# Run tests
test_search
test_navigation

# Cleanup
rm "$HISTFILE"

print "All tests passed!"
