#!/bin/bash
# Link these dotfiles into your home folder. Safe to rerun.
#
#   ./install.sh                 link everything
#   ./install.sh claude tmux     link only these groups
#   ./install.sh --dry-run       show what would change
#   ./install.sh --list          show the groups
#
# A file already in the way is renamed to <name>.backup-<time>, never deleted.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=false

# link <path in this repo> <path in home>
link() {
  local source="$REPO/$1" target="$HOME/$2"
  if [ ! -e "$source" ]; then
    echo "missing in repo: $1" >&2
    return 1
  fi
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    echo "ok      ~/$2"
    return
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    echo "backup  ~/$2 -> $(basename "$target").backup-$STAMP"
    $DRY_RUN || mv "$target" "$target.backup-$STAMP"
  fi
  echo "link    ~/$2"
  $DRY_RUN || { mkdir -p "$(dirname "$target")"; ln -s "$source" "$target"; }
}

# --- groups: to add an app, add it to GROUPS_ALL and describe, and write install_<name> ---

GROUPS_ALL="zsh bash tmux claude aerospace zed"

describe() {
  case "$1" in
    zsh)       echo "zsh settings (needs Oh My Zsh and the Spaceship theme)" ;;
    bash)      echo "Bash settings, and .inputrc for Bash's line editing" ;;
    tmux)      echo "tmux settings" ;;
    claude)    echo "Claude Code settings, skills and status line (needs jq)" ;;
    aerospace) echo "AeroSpace window manager (macOS only)" ;;
    zed)       echo "Zed editor settings and shortcuts" ;;
  esac
}

install_zsh() {
  local name
  for name in .zshrc .zprofile .zsh_exports; do
    link "zsh/$name" "$name"
  done
}

install_bash() {
  local name
  for name in .bash_aliases .bash_exports .bash_options .bash_profile .inputrc; do
    link "bash/$name" "$name"
  done
}

install_tmux() {
  link tmux/.tmux.conf .config/tmux/tmux.conf
  if [ -e "$HOME/.tmux.conf" ]; then
    echo "note    ~/.tmux.conf also exists, and tmux may load both. Remove it if it's old."
  fi
}

install_claude() {
  local name skill
  for name in settings.json CLAUDE.md keybindings.json statusline/statusline.sh \
              agents rules output-styles themes workflows; do
    link "claude/$name" ".claude/$name"
  done
  # One link per skill: Claude Code keeps its own files in ~/.claude/skills.
  # Rerun this script after adding a skill.
  for skill in "$REPO"/claude/skills/*/; do
    [ -d "$skill" ] || continue
    name="$(basename "$skill")"
    link "claude/skills/$name" ".claude/skills/$name"
  done
}

install_aerospace() {
  link aerospace/aerospace.toml .config/aerospace/aerospace.toml
}

install_zed() {
  link zed/settings.json .config/zed/settings.json
  link zed/keymap.json .config/zed/keymap.json
}

# --- run ----------------------------------------------------------------------

selected=""
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --list)
      for group in $GROUPS_ALL; do printf '%-10s %s\n' "$group" "$(describe "$group")"; done
      exit 0 ;;
    -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)
      case " $GROUPS_ALL " in
        *" $arg "*) selected="$selected $arg" ;;
        *) echo "Unknown group '$arg'. Choose from: $GROUPS_ALL" >&2; exit 1 ;;
      esac ;;
  esac
done

for group in ${selected:-$GROUPS_ALL}; do
  "install_$group"
done
