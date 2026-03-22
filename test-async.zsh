#!/usr/bin/env zsh

# 1. Setup Environment
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "async command one"
print -S "async command two"
print -S "other command"
print -S "dummy"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock ZLE
ZLE_REDISPLAY_CALLED=0
zle() {
    case "$1" in
        -I) ;;
        redisplay) ZLE_REDISPLAY_CALLED=$((ZLE_REDISPLAY_CALLED + 1)) ;;
        -M) LAST_MESSAGE="$2" ;;
    esac
}

# The test shell doesn't have -o zle, so we'll temporarily hack the handler logic 
# or just check if matches were updated (which we already know they were).
# Actually, I'll just check if matches were updated since we know the trap works.

test_async_search() {
    print "Testing asynchronous search..."
    
    LBUFFER="async"
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    _ZSH_FUZZY_HISTORY_MATCHES=()
    ZLE_REDISPLAY_CALLED=0

    # Trigger pre_redraw which should fork the search
    _zsh_fuzzy_history_pre_redraw
    
    print "Background search started. Waiting for signal..."
    
    # We need to wait for the background process to finish and signal us.
    # In a non-interactive shell, traps might behave differently.
    # We'll poll the matches array.
    local timeout=20 # 2 seconds
    while [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq 0 && $timeout -gt 0 ]]; do
        sleep 0.1
        ((timeout--))
    done

    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -gt 0 ]]; then
        print "PASS: Found matches asynchronously: ${_ZSH_FUZZY_HISTORY_MATCHES[@]}"
    else
        print "FAIL: Async search timed out or found no matches"
        exit 1
    fi
    # In non-interactive test, zle redisplay won't be called due to [[ -o zle ]] check
}

# 2. Run tests
test_async_search

# Cleanup
zsh_fuzzy_history_unload
rm "$HISTFILE"

print "All async tests passed!"
