# Warn in every new shell when the disk holding $HOME is 85% full or more.
() {
  local used
  used=$(df -P ~ 2>/dev/null | awk 'NR == 2 { sub("%", "", $5); print $5 }')
  if [[ -n $used ]] && (( used >= 85 )); then
    print -P "%F{red}Disk is ${used}% full.%f Merged Claude worktrees are pruned on the next ctrl+a w/a launch; see \`df -h ~\` and ~/project/worktrees."
  fi
}
