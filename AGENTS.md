# Agent instructions

## Workflow

- Never commit to `main`. Branch from `main` as `feature/`, `fix/`, `chore/` or
  `docs/` plus a lowercase, hyphenated name. Keep one focused change per branch.
- Open a pull request using the template (Changes, Checks, Version). Merge only
  when the owner asks; merges are squash merges.
- Releases are batched. A PR that changes what users get adds a bullet under
  **Unreleased** in `CHANGELOG.md` and keeps the version.
- Release only when the owner asks: a release PR on `chore/release-x.y.z`,
  titled `Release x.y.z (vx.y.z)`, bumps every file in `.github/version-files`
  and renames **Unreleased** to `[x.y.z] - YYYY-MM-DD`, with a new, empty
  **Unreleased** above it. Merging it publishes the release, with that section
  as its notes.
- Never commit secrets, account data or build output.
- Keep real secrets outside the project folder. The deny rules in
  `.claude/settings.json` stop Claude's file tools and simple shell reads
  (`cat`, `head`, `tail`) of secret files, but a script or a search such as
  `grep -r` can still open them, and Codex has no such rules.

## Verification

- Before saying a change is done, use the `verify` skill
  (`.claude/skills/verify/SKILL.md`): run the fast checks, then run the project
  and use the change as a user would. Report what you ran and what it showed in
  the PR's **Checks** section, including what was not verified.
- Never say a check passed without running it in this session and showing
  its output.
- For a bug, first reproduce it with a test that fails, then fix it and show
  the same test passing.
- Prefer tests that use the feature end to end. For code with clear rules
  (parsing, encoding, money, migrations), add property tests.
- Never skip a failing or flaky test, add sleeps, or retry until it passes. If
  you cannot find the cause, say so.
- A change never loosens its own checks: don't weaken, skip or delete tests,
  or change CI, hooks or `REVIEW.md`, to make it pass. Changes to CI, hooks and
  `REVIEW.md` get their own PR. New tests for the change belong in the same PR,
  and so do updates to tests for behaviour it changes on purpose; **Checks**
  says why each existing test changed.
- After three failed rounds of fixing the same problem, stop and ask the owner.
- Reviews follow `REVIEW.md`. Before opening a pull request that changes logic in
  code, CI, hooks or scripts, run `/code-review high` once, on the finished diff,
  plus `/security-review` when it touches credentials, network code, an updater or
  CI. Fix each finding, or say in **Checks** why it stays, then rerun the tests.
  Review again only when a fix changed the approach.
- Don't review documentation, text, version bumps or files copied unchanged from
  the project template. Say in **Checks** that the review was skipped, and why.
- Hooks in `.claude/settings.json` (Claude Code) and `.codex/hooks.json`
  (Codex) run the same scripts: they install dependencies when a session starts
  (`.claude/hooks/setup.sh`) and run the fast checks before the agent stops with
  uncommitted changes or commits it hasn't pushed (`run-checks.sh`). Reading
  secrets and force-pushing are denied in `.claude/settings.json`.

## Project

TODO: One paragraph on what this project is and how it is structured.

## Commands

| Task  | Command |
|-------|---------|
| Setup | TODO    |
| Run   | TODO    |
| Test  | TODO    |
| Build | TODO    |

## Version files

TODO: The files that hold the version (the same list as `.github/version-files`).

## Project rules

TODO: Things an agent must know here, such as "tests never contact the real
service" or "UI changes stay on the main thread". Delete this section if there
are none.
