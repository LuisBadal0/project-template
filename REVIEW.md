# Review guide

What a reviewer (person or agent) checks in every pull request. Reviews use the
copy of this file on `main`; a pull request that edits it does not change how
that same pull request is reviewed.

## Focus

- Correctness: does the change do what the PR says, including edge cases and
  error paths?
- Evidence: does **Checks** show the change was run, not only that unit tests
  pass? Say so when it was not.
- Tests: are new behaviours covered, preferably by a test that uses the feature
  as a user would? Were any existing tests changed, weakened, skipped or
  deleted, and does **Checks** say why?
- Secrets and privacy: no credentials, account data, device identifiers or
  personal data in code, fixtures, logs or screenshots.
- Scope: one focused change; `CHANGELOG.md` updated if users notice it.

## What failure looks like here

TODO: The ways a change can break this project for the people using it, most
serious first. Make each one something a reviewer can see in a diff, such as
"UI code never calls the network directly" or "tests never use a real account".
Flag these as **Important**.

## How to report

- Give each finding a file and line and the concrete case that fails: the
  input, state or steps, and what goes wrong. A guess from a name is not a
  finding.
- Tag each finding:
  - **Important**: must be fixed before merging.
  - **Nit**: optional improvement. At most three per review.
  - **Pre-existing**: a problem the change did not introduce. List these
    separately; they are not the author's.
- Start the summary with the number of **Important** findings. When there is
  nothing to fix, say so in one line.
- Don't repeat a finding that was already answered on the pull request.

## Skip

- Lockfiles, beyond their version fields.
- Generated files.
- Formatting that the formatter or `.editorconfig` already decides.

## Review rounds

If a pull request reaches a third round of review on the same problems, stop
listing findings and recommend rethinking the approach instead.

## Keep it short

When a review misses a bug that later breaks something, add a rule above. Remove
rules that no longer catch anything.
