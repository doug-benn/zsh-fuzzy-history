#!/usr/bin/env zsh

# 1. Setup Environment
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "ls -la"
print -S "git status"
print -S "docker compose up"
print -S "dummy"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock ZLE
if ! builtin functions zle >/dev/null 2>&1; then
    zle() { : }
fi

test_substring() {
    local sub="$1"
    local expected="$2"
    
    print -n "Testing substring '$sub'... "
    LBUFFER="$sub"
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    
    # Trigger redraw
    _zsh_fuzzy_history_pre_redraw
    
    local found=false
    for match in $_ZSH_FUZZY_HISTORY_MATCHES; do
        if [[ "$match" == *"$expected"* ]]; then
            found=true
            break
        fi
    done
    
    if $found; then
        print "PASS (found '$expected')"
    else
        print "FAIL (did not find '$expected' in matches: ${_ZSH_FUZZY_HISTORY_MATCHES[@]})"
        exit 1
    fi
}

# 2. Run tests
test_substring "la" "ls -la"
test_substring "stat" "git status"
test_substring "comp" "docker compose up"

# Cleanup
rm "$HISTFILE"

print "All substring tests passed!"
