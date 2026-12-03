# AGENTS.md

Guidance for coding agents working in this personal dotfiles repository (`~/.dotfiles`).

## Git Workflow

**Always commit and push any changes to GitHub (`main`) before finishing.** This repo is an exception to the usual branch + PR rule: commit and push directly to `main`, and do not create branches or PRs here.

**Other machines update themselves from GitHub**, so pushing is what delivers a change everywhere. `zsh/zsh.d/9_autoupdate.zsh` makes a new shell check GitHub at most once an hour, in the background; if `main` moved it runs `~/.dotfiles/update.sh --auto`, which pulls (stashing and restoring local edits) and re-runs `init.sh`, and the next shell prints one line saying so. Log: `~/.cache/dotfiles-update.log`. To update a machine right away, run `dfu` (`update.sh`) there. Never copy files between machines by hand; always go through GitHub.

Because `init.sh` runs unattended on every machine after each push, keep it idempotent and non-interactive.

## Setup & Platform Constraints

- **Installer**: `bash ~/.dotfiles/init.sh` (optional `--with-claude`; `DEBUG=1` enables `xtrace`).
- `init.sh` uses `set -o errexit -o errtrace -o nounset -o pipefail` and must remain **idempotent**.
- **Platforms**: Must work on Linux, macOS (`Darwin`), and Synology NAS (detected via `/proc/syno_platform`, which only links minimal `zsh` + `tmux` configs and skips package installs).
- On Linux, `init.sh` installs packages via `apt-get`, removes any distro `neovim` package in favor of the latest GitHub Release tarball in `/opt/nvim`, does the same for `fzf` (installed to `/usr/local/bin/fzf`, since `zshrc` needs `fzf --zsh` from 0.48+), and installs `flyctl`, `agy`, and `mise` (`node@26`).

## Layout & Symlinks

Edits in this repo affect the live environment immediately when symlinked:

| Repo path | Symlink target | Notes |
| --- | --- | --- |
| `zsh/` | `~/.zsh` | Contains `zsh.d/` and `fast-syntax-highlighting` submodule |
| `zsh/zshrc` | `~/.zshrc` | Entry point |
| `tmux.conf` | `~/.tmux.conf` | Prefix `Ctrl-a`, vi copy mode |
| `nvim/` | `~/.config/nvim` | Skipped on Synology |
| `gitconfig` | `~/.gitconfig` | Skipped on Synology |
| `gitignore` | `~/.gitignore` | Skipped on Synology |
| `ripgreprc` | `~/.ripgreprc` | Skipped on Synology |
| `gemini/antigravity-cli/settings.json` | `~/.gemini/antigravity-cli/settings.json` | Skipped on Synology |
| `gemini/antigravity-cli/title.sh` | `~/.gemini/antigravity-cli/title.sh` | Skipped on Synology |

## Architecture & Conventions

- **Neovim (`nvim/`)**: `nvim/init.lua` loads `nvim/lua/core/` (`options.lua`, `keymaps.lua`, `autocmds.lua`) and `nvim/lua/plugins/` via `lazy.nvim` (`lazy-lock.json`). Colorscheme is `Tomorrow-Night` (`nvim/colors/Tomorrow-Night.vim`).
- **Zsh (`zsh/`)**: `zsh/zshrc` sources `zsh/zsh.d/*` in alphabetical order (`0_env.zsh`, `1_aliases.zsh`, `2_prompt.zsh`), then local overrides, then `fzf --zsh`, and finally `zsh/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh`.
  - `zsh/fast-syntax-highlighting` is a **git submodule** — do not edit files inside it.
  - `fast-syntax-highlighting` **must** remain sourced last in `zsh/zshrc` (after all widgets/keybindings).

## Local Overrides

Machine-specific configs live outside this repo and must remain supported:
- `~/.config/local/zshrc`
- `~/.config/local/gitconfig`
- `~/.config/local/init.sh`
- `~/.config/local/nvim/local.lua`
