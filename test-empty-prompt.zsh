#!/usr/bin/env zsh

HISTFILE=$(mktemp)
HISTSIZE=100
SAVEHIST=100

print -S "ls -la"
print -S "ls /home"
print -S "cd /tmp"
print -S "git status"
print -S "ls -1"

source ./fuzzy-history.plugin.zsh

ACCEPT_LINE_CALLED=false
SEND_BREAK_CALLED=false

if (( ! ${+widgets} )); then
    typeset -A widgets
    widgets=(
        [redisplay]="dummy"
        [accept-line]="dummy"
        [up-line-or-history]="dummy"
        [down-line-or-history]="dummy"
        [send-break]="dummy"
    )
fi

zle() {
    if [[ "$1" == ".accept-line" ]]; then
        ACCEPT_LINE_CALLED=true
    elif [[ "$1" == ".send-break" ]]; then
        SEND_BREAK_CALLED=true
    fi
}

echo "=== Test 1: Enter on empty prompt (no prior navigation) ==="
ACCEPT_LINE_CALLED=false
LBUFFER=""
_ZSH_FUZZY_HISTORY_NAVIGATING=false
_ZSH_FUZZY_HISTORY_MATCHES=()
_ZSH_FUZZY_HISTORY_INDEX=0
_ZSH_FUZZY_HISTORY_LAST_LBUFFER=""

_zsh_fuzzy_history_accept_line

if [[ "$ACCEPT_LINE_CALLED" == "true" ]]; then
    echo "PASS: Original accept-line was called"
else
    echo "FAIL: Original accept-line was not called"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
    echo "PASS: Navigation state reset"
else
    echo "FAIL: Navigation state not reset"
    exit 1
fi

if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES[@]} -eq 0 ]]; then
    echo "PASS: Matches cleared"
else
    echo "FAIL: Matches not cleared"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_LAST_LBUFFER" == "" ]]; then
    echo "PASS: Last LBUFFER cached"
else
    echo "FAIL: Last LBUFFER not cached"
    exit 1
fi

echo ""
echo "=== Test 2: Enter after selecting a match ==="
ACCEPT_LINE_CALLED=false
LBUFFER="ls -la"
_ZSH_FUZZY_HISTORY_NAVIGATING=true
_ZSH_FUZZY_HISTORY_MATCHES=("ls -1" "ls /home" "ls -la")
_ZSH_FUZZY_HISTORY_INDEX=3
_ZSH_FUZZY_HISTORY_LAST_LBUFFER=""

_zsh_fuzzy_history_accept_line

if [[ "$ACCEPT_LINE_CALLED" == "true" ]]; then
    echo "PASS: Original accept-line was called"
else
    echo "FAIL: Original accept-line was not called"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
    echo "PASS: Navigation state reset after selecting match"
else
    echo "FAIL: Navigation state not reset"
    exit 1
fi

if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES[@]} -eq 0 ]]; then
    echo "PASS: Matches cleared"
else
    echo "FAIL: Matches not cleared"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_LAST_LBUFFER" == "ls -la" ]]; then
    echo "PASS: Last LBUFFER cached before accept"
else
    echo "FAIL: Last LBUFFER not cached correctly"
    exit 1
fi

echo ""
echo "=== Test 3: Ctrl+C clears state ==="
SEND_BREAK_CALLED=false
LBUFFER="test command"
_ZSH_FUZZY_HISTORY_NAVIGATING=true
_ZSH_FUZZY_HISTORY_MATCHES=("match 1" "match 2")
_ZSH_FUZZY_HISTORY_INDEX=1
_ZSH_FUZZY_HISTORY_LAST_LBUFFER=""

_zsh_fuzzy_history_send_break

if [[ "$SEND_BREAK_CALLED" == "true" ]]; then
    echo "PASS: Original send-break was called"
else
    echo "FAIL: Original send-break was not called"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
    echo "PASS: Navigation state reset on Ctrl+C"
else
    echo "FAIL: Navigation state not reset"
    exit 1
fi

if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES[@]} -eq 0 ]]; then
    echo "PASS: Matches cleared on Ctrl+C"
else
    echo "FAIL: Matches not cleared"
    exit 1
fi

if [[ "$_ZSH_FUZZY_HISTORY_LAST_LBUFFER" == "test command" ]]; then
    echo "PASS: Last LBUFFER cached on Ctrl+C"
else
    echo "FAIL: Last LBUFFER not cached"
    exit 1
fi

echo ""
echo "=== Test 4: Pre-redraw clears state when not navigating ==="
LBUFFER="test"
_ZSH_FUZZY_HISTORY_NAVIGATING=false
_ZSH_FUZZY_HISTORY_MATCHES=("old match")
_ZSH_FUZZY_HISTORY_INDEX=1
_ZSH_FUZZY_HISTORY_LAST_LBUFFER="different"

_zsh_fuzzy_history_pre_redraw

if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES[@]} -eq 0 ]]; then
    echo "PASS: Pre-redraw cleared matches for different buffer"
else
    echo "FAIL: Pre-redraw did not clear matches"
    exit 1
fi

rm "$HISTFILE"

echo ""
echo "All empty prompt tests passed!"
