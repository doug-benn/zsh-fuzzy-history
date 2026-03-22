#!/usr/bin/env zsh

# 1. Setup Environment
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "first command"
print -S "second command"
print -S "third command"
print -S "dummy"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock ZLE
if ! builtin functions zle >/dev/null 2>&1; then
    zle() { : }
fi

test_suppression() {
    print "Testing history suppression logic..."
    
    # Simulate empty prompt and pressing Up
    LBUFFER=""
    BUFFER=""
    _ZSH_FUZZY_HISTORY_MATCHES=()
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""

    print -n "1. Pressing Up on empty prompt sets suppression... "
    _zsh_fuzzy_history_up
    if [[ "$_ZSH_FUZZY_HISTORY_SUPPRESS_NEXT" == "true" ]]; then
        print "PASS"
    else
        print "FAIL"
        exit 1
    fi

    # Simulate Zsh populating the buffer with the last command
    LBUFFER="third command"
    BUFFER="third command"

    print -n "2. Pre-redraw hook clears matches when suppressed... "
    _zsh_fuzzy_history_pre_redraw
    
    # Should be false now
    if [[ "$_ZSH_FUZZY_HISTORY_SUPPRESS_NEXT" == "false" ]] && [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq 0 ]]; then
        print "PASS"
    else
        print "FAIL (Suppress: $_ZSH_FUZZY_HISTORY_SUPPRESS_NEXT, Matches: ${#_ZSH_FUZZY_HISTORY_MATCHES})"
        exit 1
    fi

    print -n "3. Subsequent Up on populated buffer (but not navigating) still suppresses... "
    # Even though LBUFFER is now non-empty, if we are not in 'live' mode yet, 
    # pressing Up should still behave like native history.
    _zsh_fuzzy_history_up
    if [[ "$_ZSH_FUZZY_HISTORY_SUPPRESS_NEXT" == "true" ]]; then
        print "PASS"
    else
        print "FAIL"
        exit 1
    fi
}

# 2. Run tests
test_suppression

# Cleanup
rm "$HISTFILE"

print "All suppression tests passed!"
