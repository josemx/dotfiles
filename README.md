# dotfiles

Settings for my computers, linked into the home folder so edits show up in Git.

## Set up a computer

```bash
git clone https://github.com/josemx/dotfiles.git ~/Development/dotfiles
cd ~/Development/dotfiles
brew bundle              # install the tools in Brewfile
./install.sh --list      # see the groups
./install.sh --dry-run   # see what would change
./install.sh zsh tmux    # link some groups, or leave out the names for all of them
```

## Groups

| Group | Linked to | Needs |
|---|---|---|
| `zsh` | `~/` | [Oh My Zsh](https://ohmyz.sh) and the [Spaceship](https://spaceship-prompt.sh) theme |
| `bash` | `~/` | Not used day to day; handy on servers |
| `tmux` | `~/.config/tmux/` | tmux 3.2 or newer |
| `ghostty` | `~/.config/ghostty/` | Ghostty 1.3 or newer |
| `claude` | `~/.claude/` | `jq`, for the status line |
| `aerospace` | `~/.config/aerospace/` | macOS |
| `zed` | `~/.config/zed/` | |
| `emacs` | `~/.config/emacs/` | Emacs 29 or newer; `ripgrep` and `fd` for search; `cmake` and `libtool` for vterm |

## How install.sh works

- It makes a link in the home folder for each file, so this repo holds the only copy.
- It only makes links. Install the apps themselves first. `Brewfile` lists only some tools.
- It's safe to rerun. Rerun it after moving this folder, adding a Claude skill, or if an
  app replaced a link with a normal file.
- It first lists what it will do. If a config already exists, it shows how yours differs
  from the repo's and asks before changing anything. `--yes` skips the question.
- Old configs are never deleted. They move to `~/.dotfile-backups/<time>/`, with the same
  layout as the home folder. To restore one, remove the link and move the file back:

  ```bash
  rm ~/.zshrc
  mv ~/.dotfile-backups/<time>/.zshrc ~/.zshrc
  ```

  Delete old backup folders once you no longer need them.

To add an app, put its files in a new folder, then in `install.sh` add its name to
`GROUPS_ALL`, a line to `describe`, and an `install_<name>` function.

## Keep secrets out

This repo is public. Never commit passwords, tokens or API keys. Check
`claude/settings.json` and `zsh/.zsh_exports` before each commit, because they're where
one is most likely to end up.
