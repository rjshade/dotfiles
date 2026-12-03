# Claude Code in a new Rex session on my fi-dev box, shown in the Rex app.
#
#   cw [task] [prompt]   Claude in a new worktree of the web repo
#   ca [task] [prompt]   Claude in a new worktree of the admin repo
#   cw "fix the unit labels"   prompt only; the branch is named from it
#
# Each gets its own git worktree and branch (named TASK, or a timestamp),
# branched from the latest origin main, so several can run at once. Claude
# runs `yarn install` there when it needs to. Reusing a task name reopens
# that worktree. A Claude hook (~/.dotfiles/bin/require-worktree) refuses
# edits in main checkouts.
#
# The logic is in ~/.dotfiles/bin/claude-repo, which the Rex app's
# "Claude: web/admin" actions (ctrl+a w / ctrl+a a) also run.
cw() { ~/.dotfiles/bin/claude-repo web "$@" >/dev/null }
ca() { ~/.dotfiles/bin/claude-repo admin "$@" >/dev/null }
