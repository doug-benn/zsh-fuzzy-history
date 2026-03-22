# Fuzzy History

A zsh plugin that emulates PowerShell PSReadLine's history-as-you-type feature.

## Features

- Real-time fuzzy history search as you type
- Navigate with arrow keys or Ctrl+P/N
- Standout highlighting on selected item
- Uses fzf for fuzzy matching (auto-enabled if installed)
- Falls back to substring matching if fzf unavailable
- Works with emacs, vi-insert, and vi-command modes
- Clean unload support

## Installation

### Zinit

```zsh
zinit light doug-benn/zsh-fuzzy-history
```

### Znap

```zsh
znap source doug-benn/zsh-fuzzy-history
```

### Manual

```zsh
source path/to/fuzzy-history.plugin.zsh
```

## Usage

Type part of a command → matches appear below prompt → navigate with ↑/↓

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `ZSH_FUZZY_HISTORY_LIMIT` | 10 | Max matches shown |
| `ZSH_FUZZY_HISTORY_FUZZY` | auto | Enable fzf fuzzy search |
| `ZSH_FUZZY_HISTORY_MARKER` | ` > ` | Prefix for selected item |
| `ZSH_FUZZY_HISTORY_ITEM_PREFIX` | `   ` | Prefix for other items |

The header shows the current selection position: `History: 2/10`

## Keybindings

| Key | Action |
|-----|--------|
| ↑ / Ctrl+P | Select previous match |
| ↓ / Ctrl+N | Select next match |
| Enter | Execute selected command |
| Ctrl+C | Cancel |

## Requirements

- zsh 5.0+
- (Optional) fzf for fuzzy matching

## Demo

```
$ git 
History: 1/5
 > git status
   git diff
   git commit
   git push
   git pull
```

## License

MIT
