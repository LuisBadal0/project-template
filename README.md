# Project name

> **Created from the template?** Work through this list, then delete this block.
>
> 1. Replace every `TODO` (`git grep -n TODO`) in this README, `CONTRIBUTING.md`, `AGENTS.md`, `REVIEW.md`, `.claude/` and `.github/workflows/ci.yml`. In `.claude/skills/verify/SKILL.md`, describe how to start the project and use it like a user; in `.claude/hooks/`, set `SETUP_COMMAND` (install dependencies), `FORMAT_COMMAND` (format one file) and `CHECK_COMMAND` (fast checks).
> 2. Add a `LICENSE` file (MIT unless there's a reason to pick another).
> 3. Decide whether the project has releases.
>    - **Yes**, people install or download it: list each file that holds the version in `.github/version-files`. Delete `VERSION` if the project keeps its version elsewhere (`package.json`, `pyproject.toml`, `manifest.json`, ...).
>    - **No**, it is a site or a script: run `git rm VERSION CHANGELOG.md .github/version-files .github/scripts/version.sh .github/scripts/release-notes.sh .github/scripts/test-release-notes.sh .github/scripts/should-release.sh .github/scripts/test-should-release.sh`, and delete everything from the "Releases" line down in `ci.yml`. Then take releases out of the texts that `git grep -niE 'changelog|version|release' -- '*.md' .github` finds, and say in `AGENTS.md` that there are none.
> 4. In `ci.yml`, replace the placeholder test and build steps. The build step puts the files to release in `dist/`.
> 5. Add the language's entries to `.gitignore` and its package manager to `.github/dependabot.yml`.
> 6. Apply the standard GitHub settings once: `pwsh .github/scripts/apply-github-settings.ps1`. Without releases, add `-RequiredChecks build`. Every job that tests a pull request belongs in that list, or a failing one doesn't stop a merge; to pass several, run `./.github/scripts/apply-github-settings.ps1 -RequiredChecks build, test` from a PowerShell prompt.
> 7. Delete `.github/scripts/check-projects.ps1`, its test `test-check-projects.ps1`, and the "Drift check works" step in `ci.yml`. They are for the template's own folder, where `pwsh .github/scripts/check-projects.ps1` says which projects have drifted from the template.
>
> With releases, note user-facing changes under **Unreleased** in `CHANGELOG.md`. They start at the first version above `0.0.0`: when you want one, open a release PR as `CONTRIBUTING.md` describes, and merging it makes CI publish `v<version>`.

TODO: One or two sentences saying what this does and who it is for.

## Install

TODO: Where to download it and how to install it.

## Use

TODO: The main things a person can do with it.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) to set up, test and release.
Report security problems privately as described in [SECURITY.md](SECURITY.md).

## License

TODO: Name the license and link to `LICENSE`.
