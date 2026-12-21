#!/usr/bin/env bash
# Prints "true" when a push to main should publish the version, "false" when not, and
# says why on stderr. Only the push that set a version publishes it: a pull request
# merged after that release failed must not publish it with code its notes don't
# describe. Needs the full history and a signed-in gh.
# Usage, from the repository root:
#   bash .github/scripts/should-release.sh <version> <commit before the push>
set -euo pipefail

version=${1:?usage: should-release.sh <version> <commit before the push>}
before=${2:?usage: should-release.sh <version> <commit before the push>}

if gh release view "v$version" >/dev/null 2>&1; then
  echo "::notice::v$version is already released. Bump the version to publish a new release." >&2
  echo false
  exit 0
fi

dir=$(mktemp -d)
trap 'git worktree remove --force "$dir/before" 2>/dev/null || true; rm -rf "$dir"' EXIT
previous=""
if git worktree add -q --detach "$dir/before" "$before" 2>/dev/null; then
  previous=$(cd "$dir/before" && bash .github/scripts/version.sh 2>/dev/null) || previous=""
fi

if [ "$previous" = "$version" ]; then
  echo "::warning::v$version was set by an earlier push and has no release. Re-run the failed run of the push that set it, or release a new version." >&2
  echo false
else
  [ -n "$previous" ] || echo "::warning::Couldn't read the version before this push ($before), so v$version is published as if this push set it." >&2
  echo true
fi
