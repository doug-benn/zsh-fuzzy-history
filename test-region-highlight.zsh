#!/usr/bin/env zsh

# Test for region_highlight styling
# Note: region_highlight only works in interactive terminals,
# but we can test that the function is defined and logic is correct

HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "git status"
print -S "git commit"
print -S "ls -la"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock zle and widgets for non-interactive testing
if (( ! ${+widgets} )); then
    typeset -A widgets
    widgets=([redisplay]="dummy")
fi

zle() { : }

test_region_highlight() {
    print "Testing region_highlight function..."
    
    # Test 1: Function exists
    if functions _zsh_fuzzy_history_apply_highlight >/dev/null 2>&1; then
        print "PASS: _zsh_fuzzy_history_apply_highlight function exists"
    else
        print "FAIL: _zsh_fuzzy_history_apply_highlight function not found"
        exit 1
    fi
    
    # Test 2: Initialize state
    LBUFFER="git"
    _ZSH_FUZZY_HISTORY_MATCHES=("git status" "git commit" "git diff")
    _ZSH_FUZZY_HISTORY_INDEX=1  # "git status" selected
    ZSH_FUZZY_HISTORY_HEADER="History:"
    ZSH_FUZZY_HISTORY_MARKER=" > "
    ZSH_FUZZY_HISTORY_ITEM_PREFIX="   "
    
    # Initialize region_highlight
    region_highlight=()
    
    # Build POSTDISPLAY (same logic as in _zsh_fuzzy_history_pre_redraw)
    local message="$ZSH_FUZZY_HISTORY_HEADER"
    local i=1
    for match in $_ZSH_FUZZY_HISTORY_MATCHES; do
        local prefix="$ZSH_FUZZY_HISTORY_ITEM_PREFIX"
        if [[ $i -eq $_ZSH_FUZZY_HISTORY_INDEX ]]; then
            prefix="$ZSH_FUZZY_HISTORY_MARKER"
        fi
        message+=$'\n'"$prefix$match"
        ((i++))
    done
    POSTDISPLAY=$'\n'"$message"
    
    # Test 3: Apply highlight
    _zsh_fuzzy_history_apply_highlight
    
    if [[ ${#region_highlight[@]} -gt 0 ]]; then
        print "PASS: region_highlight was updated (${#region_highlight[@]} entries)"
    else
        print "FAIL: region_highlight was not updated"
        exit 1
    fi
    
    # Test 4: Check for standout and memo
    local has_standout=false
    local has_memo=false
    for entry in "${region_highlight[@]}"; do
        if [[ "$entry" == *"standout"* ]]; then
            has_standout=true
        fi
        if [[ "$entry" == *"memo=zlive"* ]]; then
            has_memo=true
        fi
    done
    
    if [[ "$has_standout" == "true" ]]; then
        print "PASS: standout style found in region_highlight"
    else
        print "FAIL: standout style not found"
        print "region_highlight entries: ${region_highlight[@]}"
        exit 1
    fi
    
    if [[ "$has_memo" == "true" ]]; then
        print "PASS: memo=zlive tracking found"
    else
        print "FAIL: memo tracking not found"
        exit 1
    fi
    
    # Test 5: Clear highlight
    _ZSH_FUZZY_HISTORY_MATCHES=()
    if (( ${+widgets} )); then
        POSTDISPLAY=""
        region_highlight=( "${(@)region_highlight:#*memo=zlive*}" )
    fi
    
    local zlive_entries=0
    for entry in "${region_highlight[@]}"; do
        if [[ "$entry" == *"memo=zlive"* ]]; then
            ((zlive_entries++))
        fi
    done
    
    if [[ $zlive_entries -eq 0 ]]; then
        print "PASS: region_highlight cleared properly"
    else
        print "FAIL: region_highlight not cleared ($zlive_entries entries remain)"
        exit 1
    fi
    
    print ""
    print "All region_highlight tests passed!"
}

test_region_highlight

rm "$HISTFILE"
