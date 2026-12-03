# Keep these dotfiles current on every machine without logging in to update
# them: at most once an hour, a new shell checks GitHub in the background and,
# if main has moved, pulls and re-runs init.sh (~/.dotfiles/update.sh --auto).
# The next shell prints one line saying it updated (or failed). Output goes to
# ~/.cache/dotfiles-update.log.
() {
  zmodload zsh/datetime
  local cache=~/.cache
  local stamp=$cache/dotfiles-update.stamp
  local notice=$cache/dotfiles-update.notice
  local last

  if [[ -f $notice ]]; then
    print -P "%F{yellow}$(<$notice)%f"
    rm -f $notice
  fi

  [[ -x ~/.dotfiles/update.sh ]] || return
  [[ -f $stamp ]] && last=$(<$stamp)
  (( EPOCHSECONDS - ${last:-0} < 3600 )) && return

  mkdir -p $cache
  print $EPOCHSECONDS >| $stamp
  ~/.dotfiles/update.sh --auto >>|$cache/dotfiles-update.log 2>&1 &!
}
