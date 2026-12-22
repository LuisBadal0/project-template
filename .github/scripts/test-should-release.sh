#!/usr/bin/env bash
# Tests should-release.sh on a made-up repository, with a fake gh.
# Usage, from the repository root: bash .github/scripts/test-should-release.sh
set -uo pipefail

scripts="$(cd "$(dirname "$0")" && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failures=0

mkdir "$tmp/bin"
printf '#!/usr/bin/env bash\n[ "$*" = "release view v$RELEASED" ]\n' > "$tmp/bin/gh"
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH"

mkdir -p "$tmp/repo/.github/scripts"
cp "$scripts/should-release.sh" "$scripts/version.sh" "$tmp/repo/.github/scripts"
cd "$tmp/repo" || exit 1
git init -q
git config core.autocrlf false
git config user.name test
git config user.email test@example.com
echo VERSION > .github/version-files
commit() { # version; prints the commit
  echo "$1" > VERSION
  git add -A
  git commit -q --allow-empty -m "$1"
  git rev-parse HEAD
}
old=$(commit 1.0.0)
release=$(commit 1.1.0)
later=$(commit 1.1.0)
broken=$(commit "not a version")
fixed=$(commit 1.1.0)

expect() { # name, expected output, released version, commit before the push, pushed commit
  local out
  git checkout -q "$5"
  if out=$(RELEASED="$3" bash .github/scripts/should-release.sh 1.1.0 "$4" 2> "$tmp/err") && [ "$out" = "$2" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: got '$out'"; cat "$tmp/err"; failures=$((failures + 1))
  fi
}

expect "publishes from the push that sets the version" true 1.0.0 "$old" "$release"
expect "doesn't publish from a later push" false 1.0.0 "$release" "$later"
expect "doesn't publish a released version again" false 1.1.0 "$old" "$release"
expect "publishes when the previous version can't be read" true 1.0.0 "$broken" "$fixed"
expect "publishes when the previous commit is unknown" true 1.0.0 0000000000000000000000000000000000000000 "$release"
if [ "$(git worktree list | wc -l)" -eq 1 ]; then
  echo "ok   leaves no worktree behind"
else
  echo "FAIL leaves no worktree behind"; failures=$((failures + 1))
fi

[ "$failures" -eq 0 ] || { echo "$failures failed"; exit 1; }
