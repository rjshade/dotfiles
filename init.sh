#!/bin/bash
set -o errexit
set -o errtrace
set -o nounset
set -o pipefail
# Set DEBUG=1 to trace each command as it runs.
if [[ -n "${DEBUG:-}" ]]; then set -o xtrace; fi

INSTALL_CLAUDE=false
for arg in "$@"; do
  case "$arg" in
    --with-claude) INSTALL_CLAUDE=true ;;
    -h|--help)
      echo "Usage: bash ~/.dotfiles/init.sh [--with-claude]"
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PLATFORM=$(uname)
IS_SYNOLOGY=false
if [ -f /proc/syno_platform ]; then
  IS_SYNOLOGY=true
fi

# Delete existing symlinks (or backup files if not symlinks)
backup_dir=""
if [[ $PLATFORM == "Linux" ]]; then
  backup_tmp_path=/tmp/dotfiles
  mkdir -p "$backup_tmp_path"
  backup_dir=$(mktemp -p "${backup_tmp_path}" -d)
elif [[ $PLATFORM == "Darwin" ]]; then
  backup_dir=$(mktemp -d)
fi

# Helper to backup existing file/symlink and create new symlink
link_dotfile() {
  local target="$1"
  local link_path="$2"
  if [ -h "$link_path" ]; then
    rm "$link_path"
  elif [ -e "$link_path" ]; then
    mv "$link_path" "$backup_dir"
  fi
  ln -s "$target" "$link_path"
}

# Install homebrew
if [[ $PLATFORM == "Darwin" ]]; then
  if ! [ -x "$(command -v brew)" ]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
fi

cd "$DOTFILES_DIR"
git submodule init
git submodule update

# --- Core configs (all platforms) ---

link_dotfile "$DOTFILES_DIR/zsh" ~/.zsh
link_dotfile "$DOTFILES_DIR/zsh/zshrc" ~/.zshrc

link_dotfile "$DOTFILES_DIR/tmux.conf" ~/.tmux.conf

if [[ $IS_SYNOLOGY == false ]]; then
  # --- Full configs ---

  mkdir -p ~/.config
  link_dotfile "$DOTFILES_DIR/nvim" ~/.config/nvim
  link_dotfile "$DOTFILES_DIR/gitignore" ~/.gitignore
  link_dotfile "$DOTFILES_DIR/ripgreprc" ~/.ripgreprc
  link_dotfile "$DOTFILES_DIR/gitconfig" ~/.gitconfig

  mkdir -p ~/.gemini/antigravity-cli
  link_dotfile "$DOTFILES_DIR/gemini/antigravity-cli/settings.json" ~/.gemini/antigravity-cli/settings.json
  link_dotfile "$DOTFILES_DIR/gemini/antigravity-cli/title.sh" ~/.gemini/antigravity-cli/title.sh
fi

# mise installs these into each new Node version, so a Node upgrade doesn't
# lose the fi-dev CLI. Only on the Mac: fi-dev servers don't run fi-dev, and
# can't read its registry.
if [[ $PLATFORM == "Darwin" ]]; then
  link_dotfile "$DOTFILES_DIR/default-npm-packages" ~/.default-npm-packages
fi

if find "$backup_dir" -mindepth 1 -print -quit | grep -q .; then
  echo -e "\nExisting dotfiles moved to ${backup_dir}\n\tls -a ${backup_dir}\n"
fi

# Run local config init, if it exists.
localconfig_path=~/.config/local/init.sh
if [ -e "$localconfig_path" ]; then sh "$localconfig_path"; fi

if [[ $IS_SYNOLOGY == false ]]; then
  SUDO=""
  if [ "$(id -u)" -ne 0 ]; then
    SUDO="sudo"
  fi

  # Platform specific installation
  if [[ $PLATFORM == "Linux" ]]; then
    $SUDO apt-get update
    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y \
      zsh tmux ripgrep cmake jq git-lfs gh curl tar unzip xz-utils

    # Install latest fzf from GitHub Releases: zshrc runs `fzf --zsh`, which
    # needs 0.48+, and distro packages (Ubuntu 24.04 has 0.44) lag behind
    case "$(uname -m)" in
      x86_64) fzf_arch="amd64" ;;
      aarch64|arm64) fzf_arch="arm64" ;;
      *) fzf_arch="" ;;
    esac
    if [[ -n "$fzf_arch" ]]; then
      if dpkg -s fzf >/dev/null 2>&1; then
        $SUDO env DEBIAN_FRONTEND=noninteractive apt-get remove -y fzf
      fi
      fzf_latest="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/junegunn/fzf/releases/latest | sed 's|.*/v||')"
      fzf_current=""
      if [ -x /usr/local/bin/fzf ]; then
        fzf_current="$(/usr/local/bin/fzf --version | awk '{print $1}')"
      fi
      if [[ -n "$fzf_latest" && "$fzf_current" != "$fzf_latest" ]]; then
        fzf_tmp="$(mktemp -d)"
        curl -fsSL "https://github.com/junegunn/fzf/releases/download/v${fzf_latest}/fzf-${fzf_latest}-linux_${fzf_arch}.tar.gz" \
          | tar -C "$fzf_tmp" -xzf -
        $SUDO install -m 0755 "${fzf_tmp}/fzf" /usr/local/bin/fzf
        rm -rf "$fzf_tmp"
      fi
    else
      $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y fzf
    fi

    # Install latest Neovim from GitHub Releases (distro apt packages lag far behind)
    case "$(uname -m)" in
      x86_64) nvim_arch="x86_64" ;;
      aarch64|arm64) nvim_arch="arm64" ;;
      *) nvim_arch="" ;;
    esac
    if [[ -n "$nvim_arch" ]]; then
      if dpkg -s neovim >/dev/null 2>&1; then
        $SUDO env DEBIAN_FRONTEND=noninteractive apt-get remove -y neovim
      fi
      nvim_latest="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/neovim/neovim/releases/latest | sed 's|.*/||')"
      nvim_current=""
      if [ -x /opt/nvim/bin/nvim ]; then
        nvim_current="$(/opt/nvim/bin/nvim --version | head -n 1 | awk '{print $2}')"
      fi
      if [[ -z "$nvim_latest" || "$nvim_current" != "$nvim_latest" ]]; then
        nvim_tarball="nvim-linux-${nvim_arch}.tar.gz"
        nvim_tmp="$(mktemp -d)"
        curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/${nvim_tarball}" -o "${nvim_tmp}/${nvim_tarball}"
        $SUDO rm -rf /opt/nvim
        $SUDO mkdir -p /opt/nvim
        $SUDO tar -C /opt/nvim --strip-components=1 -xzf "${nvim_tmp}/${nvim_tarball}"
        rm -rf "$nvim_tmp"
      fi
      $SUDO ln -sf /opt/nvim/bin/nvim /usr/local/bin/nvim
    else
      $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y neovim
    fi
  elif [[ $PLATFORM == "Darwin" ]]; then
    brew install tmux nvim fzf ripgrep cmake jq git-lfs gh flyctl
  fi

  # Install flyctl on Linux if missing
  if [[ $PLATFORM == "Linux" ]] && ! command -v flyctl >/dev/null 2>&1 && [ ! -x "$HOME/.fly/bin/flyctl" ]; then
    curl -L https://fly.io/install.sh | sh
  fi

  # Install Antigravity CLI (agy) if missing
  if ! command -v agy >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/agy" ]; then
    curl -fsSL https://antigravity.google/cli/install.sh | bash
  fi

  # Install mise and Node.js 26 if missing
  if ! command -v mise >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/mise" ]; then
    curl -fsSL https://mise.run | sh
  fi
  MISE_BIN="$(command -v mise || echo "$HOME/.local/bin/mise")"
  if [ -x "$MISE_BIN" ]; then
    "$MISE_BIN" use --global node@26
  fi

  # Set zsh as default shell if it isn't already
  target_user="${USER:-$(id -un)}"
  current_shell="$(getent passwd "$target_user" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"
  if [ "$(basename "$current_shell")" != "zsh" ] && command -v zsh &> /dev/null; then
    $SUDO chsh -s "$(command -v zsh)" "$target_user"
  fi

  # Install Claude Code (opt-in via --with-claude)
  if [[ $INSTALL_CLAUDE == true ]]; then
    curl -fsSL https://claude.ai/install.sh | bash
  fi
fi
