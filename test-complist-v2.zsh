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
# We use a global array to capture matches
COMPADD_MATCHES=()
compadd() {
    local i
    for (( i=1; i<=$#; i++ )); do
        if [[ "${@[$i]}" == "-a" ]]; then
            local array_name="${@[$((i+1))]}"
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
    print -n "Testing if zstyles are set for :completion:*... "
    # Check if 'menu select' is set for at least one :completion: style
    local styles=$(zstyle -L | grep ":completion:" | grep "menu" | grep "select")
    if [[ -z "$styles" ]]; then
        print "FAIL: No 'menu select' style found for completions"
        exit 1
    fi
    print "PASS"
}

test_completer_logic() {
    print "Testing completer logic with LBUFFER='ls'..."
    LBUFFER="ls"
    COMPADD_MATCHES=()
    
    # Run the completer function
    _zsh_fuzzy_history_completer
    
    print "Matches found in compadd: ${COMPADD_MATCHES[@]}"
    
    if [[ ${#COMPADD_MATCHES} -eq 2 ]]; then
        print "PASS: Found 2 expected matches"
    else
        print "FAIL: Expected 2 matches, found ${#COMPADD_MATCHES}"
        exit 1
    fi
}

test_widget_registration() {
    print -n "Testing if widgets are registered... "
    if (( ${+widgets[zsh-live-history-choices]} )); then
        print "PASS"
    else
        print "FAIL: Widget zsh-live-history-choices not found"
        exit 1
    fi
}

# 4. Run tests
test_module_loading
test_styles
test_completer_logic
test_widget_registration

# Cleanup
rm "$HISTFILE"

print "All tests passed!"
