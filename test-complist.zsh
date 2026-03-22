#!/usr/bin/env zsh

# 1. Setup Environment
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "ls -la"
print -S "ls /home"
print -S "git status"
print -S "dummy"

# Mock compadd
compadd() {
    local i
    for (( i=1; i<=$#; i++ )); do
        if [[ "${@[$i]}" == "-a" ]]; then
            # The next argument is the array name
            local array_name="${@[$((i+1))]}"
            # Capture the elements of that array
            COMPADD_MATCHES=("${(@P)array_name}")
        fi
    done
}

# 2. Source the plugin
source ./fuzzy-history.plugin.zsh

# 3. Test Functions
test_module_loading() {
    print -n "Testing if complist is loaded... "
    if zmodload | grep -q "zsh/complist"; then
        print "PASS"
    else
        print "FAIL"
        exit 1
    fi
}

test_styles() {
    print -n "Testing if zstyles are set... "
    local styles=$(zstyle -L ":completion:zsh-live-history:*")
    if [[ -z "$styles" ]]; then
        print "FAIL: No zstyles found for live-history"
        exit 1
    fi
    print "PASS"
}

test_completer_logic() {
    print "Testing completer logic with LBUFFER='ls'..."
    LBUFFER="ls"
    
    # Run the completer function
    _zsh_fuzzy_history_completer
    
    print "Matches found: ${COMPADD_MATCHES[@]}"
    
    # We expect "ls /home" and "ls -la" in the matches
    local matches_found=0
    for arg in "${COMPADD_MATCHES[@]}"; do
        [[ "$arg" == "ls /home" ]] && ((matches_found++))
        [[ "$arg" == "ls -la" ]] && ((matches_found++))
    done

    if [[ $matches_found -eq 2 ]]; then
        print "PASS: Found expected history matches"
    else
        print "FAIL: Expected 2 matches for 'ls', found $matches_found"
        exit 1
    fi
}

# 4. Run tests
test_module_loading
test_styles
test_completer_logic

# Cleanup
rm "$HISTFILE"

print "All complist logic tests passed!"
