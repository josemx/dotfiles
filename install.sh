#!/bin/bash
# Link these dotfiles into your home folder. Safe to rerun.
#
#   ./install.sh                 link everything
#   ./install.sh claude tmux     link only these groups
#   ./install.sh --dry-run       show what would change
#   ./install.sh --yes           don't ask before replacing files
#   ./install.sh --list          show the groups
#
# If a config already exists, it shows the differences and asks before changing anything.
# The old one is moved to ~/.dotfile-backups/<time>/, never deleted.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUPS=".dotfile-backups/$(date +%Y%m%d-%H%M%S)"   # in the home folder
DRY_RUN=false
ASSUME_YES=false
APPLY=false     # false while showing the plan, true while making the changes
DIFF_LINES=20   # longest diff to show for each config
new=0
replaced=0

# Color diffs like Git does, but only in a terminal. Set NO_COLOR=1 to turn it off.
RED="" GREEN="" CYAN="" RESET=""
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
  RED=$'\033[31m' GREEN=$'\033[32m' CYAN=$'\033[36m' RESET=$'\033[0m'
fi

color_diff() {
  sed -e "s/^-.*/$RED&$RESET/" -e "s/^+.*/$GREEN&$RESET/" -e "s/^@@.*/$CYAN&$RESET/"
}

# Show how an existing config differs from the one in this repo.
show_diff() {
  local current="$1" source="$2" changes total
  if [ -L "$current" ]; then
    echo "          now a link to $(readlink "$current")"
    [ -e "$current" ] || { echo "          which no longer exists"; return 0; }
  fi
  # diff exits with 1 when the files differ, which isn't an error here.
  changes="$(diff -ruN "$current" "$source" | grep -vE '^(diff |--- |\+\+\+ )' || true)"
  if [ -z "$changes" ]; then
    echo "          same content"
    return 0
  fi
  echo "          ${RED}$(grep -c '^-' <<<"$changes" || true) lines only in yours (-)${RESET}," \
       "${GREEN}$(grep -c '^+' <<<"$changes" || true) only in the repo (+)${RESET}"
  sed -n "1,${DIFF_LINES}p" <<<"$changes" | color_diff | sed 's/^/          | /'
  total="$(grep -c '' <<<"$changes")"
  if [ "$total" -gt "$DIFF_LINES" ]; then
    echo "          ... $((total - DIFF_LINES)) more lines. To see them all:"
    echo "          diff -ruN \"$current\" \"$source\""
  fi
}

# link <path in this repo> <path in home>
link() {
  local source="$REPO/$1" target="$HOME/$2"
  if [ ! -e "$source" ]; then
    echo "missing in repo: $1" >&2
    return 1
  fi
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    $APPLY || echo "ok        ~/$2"
    return 0
  fi

  if ! $APPLY; then
    if [ -e "$target" ] || [ -L "$target" ]; then
      replaced=$((replaced + 1))
      echo "replace   ~/$2"
      show_diff "$target" "$source"
    else
      new=$((new + 1))
      echo "new       ~/$2"
    fi
    return 0
  fi

  if [ -e "$target" ] || [ -L "$target" ]; then
    # Keep the path, so configs with the same name don't overwrite each other.
    mkdir -p "$(dirname "$HOME/$BACKUPS/$2")"
    mv "$target" "$HOME/$BACKUPS/$2"
    echo "backup    ~/$BACKUPS/$2"
  fi
  mkdir -p "$(dirname "$target")"
  ln -s "$source" "$target"
  echo "linked    ~/$2"
}

# --- groups: to add an app, add it to GROUPS_ALL and describe, and write install_<name> ---

GROUPS_ALL="zsh bash tmux ghostty claude aerospace zed emacs"

describe() {
  case "$1" in
    zsh)       echo "zsh settings (needs Oh My Zsh and the Spaceship theme)" ;;
    bash)      echo "Bash settings, and .inputrc for Bash's line editing" ;;
    tmux)      echo "tmux settings" ;;
    ghostty)   echo "Ghostty terminal settings" ;;
    claude)    echo "Claude Code settings, skills and status line (needs jq)" ;;
    aerospace) echo "AeroSpace window manager (macOS only)" ;;
    zed)       echo "Zed editor settings and shortcuts" ;;
    emacs)     echo "Emacs settings (needs Emacs 29 or newer)" ;;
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
  if ! $APPLY && [ -e "$HOME/.tmux.conf" ]; then
    echo "note      ~/.tmux.conf also exists, and tmux may load both. Remove it if it's old."
  fi
}

install_ghostty() {
  link ghostty/config.ghostty .config/ghostty/config.ghostty
  local mac_config="Library/Application Support/com.mitchellh.ghostty/config.ghostty"
  if ! $APPLY && [ -e "$HOME/$mac_config" ]; then
    echo "note      ~/$mac_config also exists."
    echo "          Ghostty reads both, and Cmd+, may open that one. Remove it if it's old."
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
  link aerospace/assemble.sh .config/aerospace/assemble.sh
}

install_zed() {
  link zed/settings.json .config/zed/settings.json
  link zed/keymap.json .config/zed/keymap.json
}

install_emacs() {
  # Only init.el: Emacs keeps its packages and history in the same folder.
  link emacs/init.el .config/emacs/init.el
  local old
  for old in .emacs .emacs.el .emacs.d; do
    if ! $APPLY && [ -e "$HOME/$old" ]; then
      echo "note      ~/$old also exists, so Emacs will ignore ~/.config/emacs. Move it away."
    fi
  done
}

# --- run ----------------------------------------------------------------------

selected=""
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    -y|--yes) ASSUME_YES=true ;;
    --list)
      for group in $GROUPS_ALL; do printf '%-10s %s\n' "$group" "$(describe "$group")"; done
      exit 0 ;;
    -h|--help) sed -n '2,11p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)
      case " $GROUPS_ALL " in
        *" $arg "*) selected="$selected $arg" ;;
        *) echo "Unknown group '$arg'. Choose from: $GROUPS_ALL" >&2; exit 1 ;;
      esac ;;
  esac
done

run_groups() {
  local group
  for group in ${selected:-$GROUPS_ALL}; do
    "install_$group"
  done
}

run_groups   # show the plan
echo
echo "$new new, $replaced to replace"
if $DRY_RUN || [ $((new + replaced)) -eq 0 ]; then
  exit 0
fi

if [ "$replaced" -gt 0 ] && ! $ASSUME_YES; then
  if [ ! -t 0 ]; then
    echo "Nothing changed. Run this in a terminal to confirm, or add --yes." >&2
    exit 1
  fi
  answer=""
  read -r -p "Replace $replaced existing config(s)? The old ones move to ~/$BACKUPS. [y/N] " answer || true
  case "$answer" in
    y|Y|yes|Yes|YES) ;;
    *) echo "Nothing changed."; exit 1 ;;
  esac
fi

APPLY=true
run_groups
