#!/bin/bash
# Bring this machine's dotfiles up to date: pull the latest from GitHub, then
# re-run init.sh (which is idempotent). Local edits are stashed around the
# pull and put back; if they conflict, git keeps them in the stash.
#
#   update.sh           pull and re-run init.sh now (alias: dfu)
#   update.sh --auto    only if GitHub has new commits; leaves a one-line
#                       notice for the next shell. Run in the background by
#                       zsh/zsh.d/9_autoupdate.zsh.
#
# Other arguments are passed to init.sh, e.g. `update.sh --with-claude`.
set -o errexit
set -o nounset
set -o pipefail

DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
NOTICE=~/.cache/dotfiles-update.notice
LOG=~/.cache/dotfiles-update.log

AUTO=false
if [[ "${1:-}" == "--auto" ]]; then
  AUTO=true
  shift
fi

cd "$DOTFILES_DIR"

if [[ $AUTO == true ]]; then
  # One update at a time, even with several shells opening at once
  lock="$DOTFILES_DIR/.git/dotfiles-update.lock"
  mkdir "$lock" 2>/dev/null || exit 0
  trap 'rmdir "$lock"' EXIT

  git fetch -q origin main
  # Nothing to do if GitHub has nothing this machine lacks
  if git merge-base --is-ancestor origin/main HEAD; then
    exit 0
  fi
  echo "$(date '+%F %T') updating to $(git rev-parse --short origin/main)"
  mkdir -p "$(dirname "$NOTICE")"
  if ! { git pull --ff-only --autostash origin main && git submodule update --init && bash init.sh "$@" </dev/null; }; then
    echo "dotfiles: auto-update failed, see $LOG" > "$NOTICE"
    exit 1
  fi
  echo "dotfiles: updated to $(git log -1 --format='%h %s')" > "$NOTICE"
  exit 0
fi

git pull --ff-only --autostash origin main
git submodule update --init
bash init.sh "$@"
