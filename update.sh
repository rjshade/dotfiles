#!/bin/bash
# Bring this machine's dotfiles up to date: pull the latest from GitHub, then
# re-run init.sh (which is idempotent). Local edits are stashed around the
# pull and put back; if they conflict, git keeps them in the stash.
# Extra arguments are passed to init.sh, e.g. `update.sh --with-claude`.
set -o errexit
set -o nounset
set -o pipefail

DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

git -C "$DOTFILES_DIR" pull --ff-only --autostash origin main
git -C "$DOTFILES_DIR" submodule update --init
bash "$DOTFILES_DIR/init.sh" "$@"
