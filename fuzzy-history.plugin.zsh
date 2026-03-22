# fuzzy-history.plugin.zsh
# A Zsh plugin that mirrors the PSReadLine behavior of displaying a navigable list of command history.

# Standardized $0 handling (zsh plugin standard)
0="${${ZERO:-${0:#$ZSH_ARGZERO}}:-${(%):-%N}}"
0="${${(M)0:#/*}:-$PWD/$0}"

# Configuration options
: ${ZSH_FUZZY_HISTORY_LIMIT:=10}
: ${ZSH_FUZZY_HISTORY_MARKER:=" > "}
: ${ZSH_FUZZY_HISTORY_ITEM_PREFIX:="   "}

# Enable fuzzy search by default if fzf is available
if (( $+commands[fzf] )); then
    : ${ZSH_FUZZY_HISTORY_FUZZY:=true}
else
    : ${ZSH_FUZZY_HISTORY_FUZZY:=false}
fi

# State variables
typeset -a _ZSH_FUZZY_HISTORY_MATCHES
typeset -i _ZSH_FUZZY_HISTORY_INDEX=0
typeset -g _ZSH_FUZZY_HISTORY_PREFIX=""
typeset -g _ZSH_FUZZY_HISTORY_NAVIGATING=false
typeset -g _ZSH_FUZZY_HISTORY_LAST_LBUFFER=""
typeset -g _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT=false

# Load necessary modules
zmodload zsh/parameter 2>/dev/null
autoload -Uz add-zle-hook-widget

# Main hook function: called before redrawing the command line
_zsh_fuzzy_history_pre_redraw() {
    # If suppress flag is set, clear it and skip search
    if [[ "$_ZSH_FUZZY_HISTORY_SUPPRESS_NEXT" == "true" ]]; then
        _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT=false
        _ZSH_FUZZY_HISTORY_MATCHES=()
        _ZSH_FUZZY_HISTORY_NAVIGATING=false
        _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
        return
    fi

    # Debounce: If there are characters pending in the input buffer,
    # skip the search until the user pauses. This prevents UI lag during rapid typing.
    if [[ $PENDING -gt 0 ]] && [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
        return
    fi

    # Multi-line Protection:
    # If the buffer contains a newline and we are not already navigating,
    # disable live history to avoid interfering with internal buffer navigation.
    if [[ "$BUFFER" == *$'\n'* ]] && [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
        _ZSH_FUZZY_HISTORY_MATCHES=()
        _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
        return
    fi

    # If we are not navigating, check if the buffer has changed
    if [[ "$_ZSH_FUZZY_HISTORY_NAVIGATING" == "false" ]]; then
        if [[ "$LBUFFER" != "$_ZSH_FUZZY_HISTORY_LAST_LBUFFER" ]]; then
            _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
            _ZSH_FUZZY_HISTORY_PREFIX="$LBUFFER"
            
            # Find matches if the prefix is not empty
            if [[ -n "$_ZSH_FUZZY_HISTORY_PREFIX" ]]; then
                # Use fuzzy search with fzf if enabled and available
                if [[ "$ZSH_FUZZY_HISTORY_FUZZY" == "true" ]] && (( $+commands[fzf] )); then
                    local -a fzf_results
                    local history_text=""
                    for val in "${(v)history[@]}"; do
                        history_text+="$val"$'\n'
                    done
                    fzf_results=("${(f)$(echo "$history_text" | fzf -f "$_ZSH_FUZZY_HISTORY_PREFIX" 2>/dev/null)}")
                    
                    _ZSH_FUZZY_HISTORY_MATCHES=()
                    local -A seen
                    for match in $fzf_results; do
                        if [[ -z "$seen[$match]" ]] && [[ -n "$match" ]]; then
                            _ZSH_FUZZY_HISTORY_MATCHES+=("$match")
                            seen[$match]=1
                        fi
                        [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq $ZSH_FUZZY_HISTORY_LIMIT ]] && break
                    done
                    _ZSH_FUZZY_HISTORY_INDEX=0
                else
                    # Fallback to substring search
                    local -a indices
                    indices=(${(nk)history[(R)*${_ZSH_FUZZY_HISTORY_PREFIX}*]})
                    
                    _ZSH_FUZZY_HISTORY_MATCHES=()
                    local -A seen
                    for i in ${(On)indices}; do
                        local val="$history[$i]"
                        if [[ -z "$seen[$val]" ]]; then
                            _ZSH_FUZZY_HISTORY_MATCHES+=("$val")
                            seen[$val]=1
                        fi
                        [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq $ZSH_FUZZY_HISTORY_LIMIT ]] && break
                    done
                    _ZSH_FUZZY_HISTORY_INDEX=0
                fi
            else
                _ZSH_FUZZY_HISTORY_MATCHES=()
                _ZSH_FUZZY_HISTORY_INDEX=0
            fi
        fi
    else
        # If we are navigating, check if the user has modified the buffer away from the selection
        local current_match=""
        if [[ $_ZSH_FUZZY_HISTORY_INDEX -gt 0 ]]; then
            current_match="$_ZSH_FUZZY_HISTORY_MATCHES[$_ZSH_FUZZY_HISTORY_INDEX]"
        fi
        
        if [[ "$BUFFER" != "$current_match" ]]; then
            _ZSH_FUZZY_HISTORY_NAVIGATING=false
            _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
            _zsh_fuzzy_history_pre_redraw
            return
        fi
    fi

    # Display the matches using POSTDISPLAY
    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -gt 0 ]]; then
        local message="History: ${_ZSH_FUZZY_HISTORY_INDEX}/${#_ZSH_FUZZY_HISTORY_MATCHES}"
        local i=1
        for match in $_ZSH_FUZZY_HISTORY_MATCHES; do
            local prefix="$ZSH_FUZZY_HISTORY_ITEM_PREFIX"
            if [[ $i -eq $_ZSH_FUZZY_HISTORY_INDEX ]]; then
                prefix="$ZSH_FUZZY_HISTORY_MARKER"
            fi
            message+=$'\n'"$prefix$match"
            ((i++))
        done
        
        if (( ${+widgets} )); then
            POSTDISPLAY=$'\n'"$message"
            _zsh_fuzzy_history_apply_highlight
            zle -R
        fi
    else
        if (( ${+widgets} )); then
            POSTDISPLAY=""
            # Clear our region_highlight entries
            region_highlight=( "${(@)region_highlight:#*memo=zlive*}" )
            zle -R
        fi
    fi
}

# Apply standout styling to selected history item via region_highlight
_zsh_fuzzy_history_apply_highlight() {
    # Clear old highlights first
    region_highlight=( "${(@)region_highlight:#*memo=zlive*}" )
    
    # region_highlight positions are relative to $BUFFER + $POSTDISPLAY
    # Start at end of BUFFER (after cursor)
    local pos=$#BUFFER
    
    # Skip leading newline in POSTDISPLAY
    pos=$(( pos + 1 ))
    
    # Skip header line (dynamically calculated)
    local header_msg="History: ${_ZSH_FUZZY_HISTORY_INDEX}/${#_ZSH_FUZZY_HISTORY_MATCHES}"
    pos=$(( pos + ${#header_msg} + 1 ))
    
    local line=1
    for match in $_ZSH_FUZZY_HISTORY_MATCHES; do
        local prefix_len=${#ZSH_FUZZY_HISTORY_ITEM_PREFIX}
        
        if [[ $line -eq $_ZSH_FUZZY_HISTORY_INDEX ]]; then
            # Found the selected row - apply standout
            local end_pos=$(( pos + prefix_len + ${#match} ))
            region_highlight+=("$pos $end_pos standout,memo=zlive")
            return
        fi
        
        # Move to next line (including newline)
        pos=$(( pos + prefix_len + ${#match} + 1 ))
        ((line++))
    done
}

# Navigation widgets
_zsh_fuzzy_history_down() {
    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq 0 ]]; then
        _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT=true
        zle .down-line-or-history
        return
    fi

    _ZSH_FUZZY_HISTORY_NAVIGATING=true
    (( _ZSH_FUZZY_HISTORY_INDEX++ ))
    if [[ $_ZSH_FUZZY_HISTORY_INDEX -gt ${#_ZSH_FUZZY_HISTORY_MATCHES} ]]; then
        _ZSH_FUZZY_HISTORY_INDEX=1
    fi
    
    BUFFER="$_ZSH_FUZZY_HISTORY_MATCHES[$_ZSH_FUZZY_HISTORY_INDEX]"
    CURSOR=${#BUFFER}
    zle redisplay
}

_zsh_fuzzy_history_up() {
    if [[ ${#_ZSH_FUZZY_HISTORY_MATCHES} -eq 0 ]]; then
        _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT=true
        zle .up-line-or-history
        return
    fi

    _ZSH_FUZZY_HISTORY_NAVIGATING=true
    (( _ZSH_FUZZY_HISTORY_INDEX-- ))
    if [[ $_ZSH_FUZZY_HISTORY_INDEX -lt 1 ]]; then
        _ZSH_FUZZY_HISTORY_INDEX=${#_ZSH_FUZZY_HISTORY_MATCHES}
    fi
    
    BUFFER="$_ZSH_FUZZY_HISTORY_MATCHES[$_ZSH_FUZZY_HISTORY_INDEX]"
    CURSOR=${#BUFFER}
    zle redisplay
}

# Initialization
if [[ -n "$ZSH_VERSION" ]]; then
    # Cleanup previous instances if re-sourced
    if functions zsh_fuzzy_history_unload >/dev/null 2>&1; then
        zsh_fuzzy_history_unload
    fi

    # Register widgets
    zle -N _zsh_fuzzy_history_down
    zle -N _zsh_fuzzy_history_up
    zle -N _zsh_fuzzy_history_accept_line
    zle -N _zsh_fuzzy_history_send_break

    # Bind keys
    for map in emacs viins; do
        bindkey -M $map '^[[A' _zsh_fuzzy_history_up
        bindkey -M $map '^[OA'  _zsh_fuzzy_history_up
        bindkey -M $map '^[[B' _zsh_fuzzy_history_down
        bindkey -M $map '^[OB'  _zsh_fuzzy_history_down
        bindkey -M $map '^P'    _zsh_fuzzy_history_up
        bindkey -M $map '^N'    _zsh_fuzzy_history_down
        bindkey -M $map '^M'   _zsh_fuzzy_history_accept_line
        bindkey -M $map '^J'   _zsh_fuzzy_history_accept_line
    done
    bindkey -M vicmd 'k' _zsh_fuzzy_history_up
    bindkey -M vicmd 'j' _zsh_fuzzy_history_down
    bindkey -M vicmd '^M' _zsh_fuzzy_history_accept_line
    bindkey -M vicmd '^J' _zsh_fuzzy_history_accept_line

    # Bind Ctrl+C to our send-break wrapper
    bindkey '^C' _zsh_fuzzy_history_send_break

    # Register hook
    add-zle-hook-widget zle-line-pre-redraw _zsh_fuzzy_history_pre_redraw
fi

# Accept-line wrapper
_zsh_fuzzy_history_accept_line() {
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_MATCHES=()
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
    zle .accept-line
}

# Send-break wrapper (Ctrl+C)
_zsh_fuzzy_history_send_break() {
    _ZSH_FUZZY_HISTORY_MATCHES=()
    _ZSH_FUZZY_HISTORY_NAVIGATING=false
    _ZSH_FUZZY_HISTORY_LAST_LBUFFER="$LBUFFER"
    zle .send-break
}

# Unload function for plugin managers
zsh_fuzzy_history_unload() {
    # Remove hook
    add-zle-hook-widget -d zle-line-pre-redraw _zsh_fuzzy_history_pre_redraw

    # Clear active display
    zle -M "" 2>/dev/null

    # Restore ^C to send-break
    bindkey '^C' send-break

    # Unbind all our keybindings
    for map in emacs viins vicmd; do
        bindkey -M $map '^[[A' 2>/dev/null
        bindkey -M $map '^[OA' 2>/dev/null
        bindkey -M $map '^[[B' 2>/dev/null
        bindkey -M $map '^[OB' 2>/dev/null
        bindkey -M $map '^P' 2>/dev/null
        bindkey -M $map '^N' 2>/dev/null
        bindkey -M $map '^M' 2>/dev/null
        bindkey -M $map '^J' 2>/dev/null
    done
    bindkey -M vicmd 'k' 2>/dev/null
    bindkey -M vicmd 'j' 2>/dev/null

    # Delete widgets
    zle -D _zsh_fuzzy_history_up 2>/dev/null
    zle -D _zsh_fuzzy_history_down 2>/dev/null
    zle -D _zsh_fuzzy_history_accept_line 2>/dev/null
    zle -D _zsh_fuzzy_history_send_break 2>/dev/null

    # Cleanup variables
    unset _ZSH_FUZZY_HISTORY_MATCHES _ZSH_FUZZY_HISTORY_INDEX \
          _ZSH_FUZZY_HISTORY_PREFIX _ZSH_FUZZY_HISTORY_NAVIGATING \
          _ZSH_FUZZY_HISTORY_LAST_LBUFFER _ZSH_FUZZY_HISTORY_SUPPRESS_NEXT

    # Unfunction plugin functions
    unfunction _zsh_fuzzy_history_pre_redraw _zsh_fuzzy_history_up \
               _zsh_fuzzy_history_down _zsh_fuzzy_history_accept_line \
               _zsh_fuzzy_history_send_break zsh_fuzzy_history_unload 2>/dev/null
}

# Register unload hook for zinit (only if zinit is loaded)
(( ${+functions[@zsh-plugin-run-on-unload]} )) && @zsh-plugin-run-on-unload '{ zsh_fuzzy_history_unload; }'
