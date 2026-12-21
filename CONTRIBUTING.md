# Contributing

## Set up

TODO: Required tools and versions, then the commands to install dependencies
from the lockfile.

## Run

TODO: How to start the project locally, and how to preview it without real
accounts or devices if that applies.

## Test

TODO: The command that runs all checks. Run it before opening a pull request.

## Verify

Before opening a pull request, run the change as a user would and write what
you ran and saw in **Checks**. For agents this is the `verify` skill in
`.claude/skills/verify/`. The scripts in `.claude/hooks/` install dependencies
when an agent session starts, format each file the agent edits, and run the
fast checks whenever the agent finishes with uncommitted changes, sending it
back to fix failures. Claude Code runs them from `.claude/settings.json` and
Codex from `.codex/hooks.json`. Codex asks you to trust the project's hooks the
first time, and again after they change (`/hooks`). On Windows both run the
scripts with Git Bash, which must be installed. Agents sometimes write files
with shell commands, which aren't formatted on edit, so the fast checks should
include the formatter's check. `bash .claude/hooks/test-hooks.sh` tests the
scripts. Reviews follow [REVIEW.md](REVIEW.md); change it, CI or hooks in
their own pull request. Tests for a change go in the same pull request as the
change.

## Branches and pull requests

- Branch from `main`: `feature/<name>`, `fix/<name>`, `chore/<name>` or
  `docs/<name>`, lowercase and hyphenated. One focused change per branch.
- Open a pull request and fill in the template: **Changes**, **Checks**
  (including the risk and how to undo the change) and **Version**. CI must
  pass. Pull requests are squash-merged and the branch is deleted.
- If users will notice the change, add a bullet under **Unreleased** in
  `CHANGELOG.md`, written for them, under **Added**, **Changed**, **Fixed** or
  **Removed**. Leave the version alone.

## Versions and releases

The version follows [semantic versioning](https://semver.org) and lives in the
files listed in `.github/version-files`. CI fails if they disagree.

Releases are batched. When the maintainer decides to release, a separate pull
request on `chore/release-x.y.z`, titled `Release x.y.z (vx.y.z)`:

- picks MAJOR, MINOR or PATCH from everything under **Unreleased**;
- bumps the version in all of those files;
- renames **Unreleased** to `[x.y.z] - YYYY-MM-DD` and adds a new, empty
  **Unreleased** above it.

When it merges, CI builds the project and publishes GitHub release `vX.Y.Z` with
the files from `dist/`. Its notes are the version's `CHANGELOG.md` section,
followed by GitHub's list of merged pull requests. On public repositories, CI
also attests those files, so anyone can check that a download was built here:
`gh attestation verify <file> -R <owner>/<repo>`. CI fails when the current
version has no dated section with at least one bullet
(`.github/scripts/release-notes.sh`). Only the push that sets a version publishes
it, so a failed release is published by re-running that same run, not by the next
merge. A version that is already released is not published again, and `0.0.0` is
never released. Releases are immutable: once
published, their files and tag can't change, so a mistake is fixed by releasing
a new version. For an urgent fix, open the release pull request right after the
fix merges.

## What not to commit

Credentials, tokens, keys, `.env` files, account or device data, personal
screenshots, logs with personal data, and build output. Release files belong on
GitHub Releases.

Keep real credentials outside the project folder. `.claude/settings.json`
denies Claude Code the obvious ways of reading secret files (its file tools and
commands like `cat`), but a script or a search can still open them, and Codex
has no such rules. On macOS, Linux and WSL2, Claude Code's sandbox can enforce
this for every command (`sandbox.filesystem.denyRead`); on native Windows it
doesn't run.
