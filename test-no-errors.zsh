#!/usr/bin/env zsh

# Test that the plugin produces no unexpected errors
# This test captures stderr and checks for common error patterns

# Create a temporary history file
HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

# Populate history
print -S "ls"
print -S "git status"
print -S "test command"

# Source the plugin
source ./fuzzy-history.plugin.zsh

# Mock zle completely - use a local function
test_zle() {
    # Do nothing - we're testing that no errors occur
    :
}

# Function to run a test and capture errors
run_test() {
    local test_name="$1"
    shift
    local cmd="$@"
    
    # Run the command and capture both stdout and stderr
    local output
    local exit_code=0
    
    # Create a wrapper script that mocks zle
    output=$(zsh -c '
        source ./fuzzy-history.plugin.zsh
        zle() { : }
        unset -f zle 2>/dev/null
        '"$cmd"' 2>&1
    ' 2>&1) || exit_code=$?
    
    # Check for bad option errors
    if echo "$output" | grep -qi "bad option"; then
        print "FAIL: $test_name - found 'bad option' error"
        print "Output: $output"
        return 1
    fi
    
    # Check for other common zsh errors
    if echo "$output" | grep -qi "read-only variable"; then
        print "FAIL: $test_name - found 'read-only variable' error"
        print "Output: $output"
        return 1
    fi
    
    if echo "$output" | grep -qi "no such widget"; then
        print "FAIL: $test_name - found 'no such widget' error"
        print "Output: $output"
        return 1
    fi
    
    if echo "$output" | grep -qi "command not found"; then
        print "FAIL: $test_name - found 'command not found' error"
        print "Output: $output"
        return 1
    fi
    
    if echo "$output" | grep -qi "division by zero"; then
        print "FAIL: $test_name - found 'division by zero' error"
        print "Output: $output"
        return 1
    fi
    
    print "PASS: $test_name"
    return 0
}

# Run all tests
failed=0

print "Testing for unexpected console errors..."

# Test 1: Normal width
run_test "Normal width (80)" '
    COLUMNS=80
    ZSH_FUZZY_HISTORY_LIMIT=5
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="test"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 2: Narrow width
run_test "Narrow width (20)" '
    COLUMNS=20
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="test"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 3: Very narrow width
run_test "Very narrow width (5)" '
    COLUMNS=5
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="test"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 4: Zero width
run_test "Zero width (0)" '
    COLUMNS=0
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="test"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 5: Empty COLUMNS
run_test "Empty COLUMNS" '
    unset COLUMNS
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="test"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 6: Empty LBUFFER
run_test "Empty LBUFFER" '
    COLUMNS=80
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER=""
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 7: Single char LBUFFER
run_test "Single char LBUFFER" '
    COLUMNS=80
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    LBUFFER="l"
    _zsh_fuzzy_history_pre_redraw
' || (( failed++ ))

# Test 8: Navigate down
run_test "Navigate down" '
    COLUMNS=80
    ZSH_FUZZY_HISTORY_MATCHES=("ls" "git status")
    ZSH_FUZZY_HISTORY_INDEX=1
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    BUFFER=""
    LBUFFER=""
    _zsh_fuzzy_history_down
' || (( failed++ ))

# Test 9: Navigate up
run_test "Navigate up" '
    COLUMNS=80
    ZSH_FUZZY_HISTORY_MATCHES=("ls" "git status")
    ZSH_FUZZY_HISTORY_INDEX=1
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    BUFFER=""
    LBUFFER=""
    _zsh_fuzzy_history_up
' || (( failed++ ))

# Test 10: Accept line
run_test "Accept line" '
    ZSH_FUZZY_HISTORY_MATCHES=()
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    BUFFER="test command"
    LBUFFER="test command"
    _zsh_fuzzy_history_accept_line
' || (( failed++ ))

# Test 11: Send break
run_test "Send break" '
    ZSH_FUZZY_HISTORY_MATCHES=()
    ZSH_FUZZY_HISTORY_NAVIGATING=false
    ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
    BUFFER="test command"
    LBUFFER="test command"
    _zsh_fuzzy_history_send_break
' || (( failed++ ))

# Cleanup
rm -f "$HISTFILE"

print ""
if [[ $failed -eq 0 ]]; then
    print "All error tests passed!"
    exit 0
else
    print "$failed test(s) failed"
    exit 1
fi
