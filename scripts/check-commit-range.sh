#!/bin/sh

set -eu

if [ "$#" -ne 2 ]; then
	echo "usage: $0 <base_sha> <head_sha>" >&2
	exit 2
fi

base=$1
head=$2

repo_root=$(cd "$(dirname "$0")/.." && pwd)
checker="$repo_root/scripts/check-commit-standards.sh"

# New branches have no before SHA. Exclude only the default branch's history;
# on its first push origin/<default> already points at head, so include the root.
if [ "$base" = 0000000000000000000000000000000000000000 ] || [ -z "$base" ]; then
  default_ref="refs/remotes/origin/${DEFAULT_BRANCH:-main}"
  ref=${GITHUB_REF:-$(git -C "$repo_root" symbolic-ref -q HEAD || true)}
  if [ "$ref" != "refs/heads/${DEFAULT_BRANCH:-main}" ] &&
     git -C "$repo_root" show-ref --verify --quiet "$default_ref"; then
    range="$default_ref..$head"
  else
    range=$head
  fi
else
  range="$base..$head"
fi
commits=$(git -C "$repo_root" rev-list --no-merges "$range")

if [ -z "$commits" ]; then
	echo "No commits to check in range $base..$head (after resolving base)"
	exit 0
fi

for commit in $commits; do
	tmp=$(mktemp)
	git -C "$repo_root" log -1 --format=%B "$commit" >"$tmp"
	if ! "$checker" "$tmp"; then
		echo >&2
		echo "Offending commit: $commit" >&2
		rm -f "$tmp"
		exit 1
	fi
	rm -f "$tmp"
done

echo "Commit standards passed for range $base..$head"
