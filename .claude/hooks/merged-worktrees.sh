# SessionStart hook: lists the worktrees that are done with, so the user can
# decide to remove them. It removes nothing.
#
# Pull requests are merged with a merge commit, so a merged branch's tip is in
# main but not on its first-parent line. A new branch with no commits yet is on
# that line, and is left out.

main=origin/main
first_parents=$(git rev-list --first-parent "$main") || exit 0
found=

while read -r key value; do
  case "$key" in
    worktree) worktree=$value ;;
    HEAD) head=$value ;;
    branch)
      git merge-base --is-ancestor "$head" "$main" || continue
      grep -qxF "$head" <<< "$first_parents" && continue
      # A failed status (a worktree deleted by hand) isn't a clean one.
      status=$(git -C "$worktree" status --porcelain --ignored 2>/dev/null) || continue
      [ -z "$status" ] || continue
      found+="- $worktree (${value#refs/heads/})"$'\n'
      ;;
  esac
done < <(git worktree list --porcelain)

if [ -n "$found" ]; then
  echo "These worktrees are clean and their branches are merged. When the user's task is finished, offer to remove them with their branches:"
  printf '%s' "$found"
fi
