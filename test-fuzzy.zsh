#!/usr/bin/env zsh

# Create a temporary history file
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

print -S "git commit -m \"initial commit\""
print -S "ls -la"
print -S "git status"
print -S "dummy"

# Set fuzzy search
ZSH_FUZZY_HISTORY_FUZZY=true

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock zle
if ! builtin functions zle >/dev/null 2>&1; then
    zle() { : }
fi

test_fuzzy() {
    print "Testing fuzzy search with 'gcm'..."
    LBUFFER="gcm"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    _zsh_fuzzy_history_pre_redraw
    if [[ "$_ZSH_FUZZY_HISTORY_MATCHES[1]" == *"git commit"* ]]; then
        print "PASS: Fuzzy matched 'gcm' to 'git commit'"
    else
        print "FAIL: Expected 'git commit', got '${_ZSH_FUZZY_HISTORY_MATCHES[1]}'"
        exit 1
    fi

    print "Testing fuzzy search with 'gs'..."
    LBUFFER="gs"
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    _zsh_fuzzy_history_pre_redraw
    if [[ "$_ZSH_FUZZY_HISTORY_MATCHES[1]" == "git status" ]]; then
        print "PASS: Fuzzy matched 'gs' to 'git status'"
    else
        print "FAIL: Expected 'git status', got '${_ZSH_FUZZY_HISTORY_MATCHES[1]}'"
        exit 1
    fi
}

# Run tests
test_fuzzy

# Cleanup
rm "$HISTFILE"
