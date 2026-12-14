# Keep the fi-dev CLI current on the Mac: at most once a day, a new shell asks
# the registry for the latest version in the background and, if it's newer
# than the installed one, installs it with npm install -g. The next shell
# prints one line saying so (or that it failed). Output goes to
# ~/.cache/fi-dev-update.log. A failure is usually an expired GitHub token in
# ~/.npmrc (see the fi-dev README's Install section).
() {
  [[ $OSTYPE == darwin* ]] || return
  (( $+commands[fi-dev] && $+commands[npm] )) || return
  zmodload zsh/datetime
  local cache=~/.cache
  local stamp=$cache/fi-dev-update.stamp
  local notice=$cache/fi-dev-update.notice
  local last

  if [[ -f $notice ]]; then
    print -P "%F{yellow}$(<$notice)%f"
    rm -f $notice
  fi

  [[ -f $stamp ]] && last=$(<$stamp)
  (( EPOCHSECONDS - ${last:-0} < 86400 )) && return

  mkdir -p $cache
  print $EPOCHSECONDS >| $stamp
  {
    local installed latest
    installed=$(fi-dev --version 2>/dev/null)
    if ! latest=$(npm view @barkinglabs/fi-dev version 2>&1); then
      print -r -- "$latest"
      print "fi-dev: couldn't check for updates; see ~/.cache/fi-dev-update.log" >| $notice
    elif [[ $latest != "$installed" ]]; then
      if npm install -g @barkinglabs/fi-dev; then
        print "fi-dev: updated ${installed:-?} -> $latest" >| $notice
      else
        print "fi-dev: update to $latest failed; see ~/.cache/fi-dev-update.log" >| $notice
      fi
    fi
  } >>|$cache/fi-dev-update.log 2>&1 &!
}
