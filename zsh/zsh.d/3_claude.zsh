# Claude Code in a new Rex session on my fi-dev box, shown in the Rex app.
#
#   cw [task]   Claude in the web repo
#   ca [task]   Claude in the admin repo
#
# Without a task, Claude works in the main checkout, which the box's dev
# servers run, so changes hot-reload on localhost:8080 etc. With a task name,
# Claude works in its own git worktree on its own branch (claude -w), so
# several can run at once; a fresh worktree needs its own `yarn install`.
#
# On the Mac (which has ~/src) this targets the fi-dev Rex host; on the box
# it uses the local Rex server.
_claude_repo() {
  local repo=$1 task=$2
  local -a rex=(rex)
  local dir=~/project/$repo
  if [[ -d ~/src ]]; then
    rex+=(-S fi-dev)
    dir=/home/ubuntu/project/$repo
  fi

  local label=$repo${task:+-$task}
  local -a cmd=(claude -n $label)
  [[ -n $task ]] && cmd+=(-w $task)

  local sid client
  sid=$($rex new $label -c $dir --json -- $cmd | jq -r .session_id) || return
  # Bring it to the front in the Rex app, if one is connected
  client=$($rex client ls --json | jq -r '[.clients[] | select(.info.kind == "app")][0].client_id // empty')
  [[ -n $client ]] && $rex -C $client do session.select session_id=$sid
}
cw() { _claude_repo web "$@" }
ca() { _claude_repo admin "$@" }
