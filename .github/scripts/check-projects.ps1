#Requires -Version 7.3
<#
.SYNOPSIS
Says where the projects made from this template have drifted from it.

.DESCRIPTION
Run it from the template's own folder; it compares each project's default branch on
GitHub with the files here and changes nothing. It needs the gh CLI. It reports:
- shared files that are missing or differ. The *_COMMAND lines of the hooks are each
  project's own, and the release scripts only count where a project has version.sh;
- entries under "Secrets" in .gitignore, and deny rules and agent hooks in
  .claude/settings.json and .codex/hooks.json, that the project lacks;
- shared rules that its AGENTS.md doesn't have, whatever their line breaks;
- jobs that ran on its last 10 merged pull requests but aren't required, so a
  failing one doesn't stop a merge, and required checks that never ran on them. A
  job renamed or removed since then still shows.
A difference can be on purpose: read it before changing the project. Exits with 1
when it finds any.

.EXAMPLE
pwsh .github/scripts/check-projects.ps1
Checks every repository of this one's owner that has an AGENTS.md or agent hooks.

.EXAMPLE
./.github/scripts/check-projects.ps1 -Repo LuisBadal0/LubaTV, LuisBadal0/BoomPilot
Checks only those repositories, from a PowerShell prompt.
#>
[CmdletBinding(PositionalBinding = $false)] # a stray argument is an error
param([string[]]$Repo)

$ErrorActionPreference = 'Stop'
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'The GitHub CLI (gh) is required.' }
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = Resolve-Path "$PSScriptRoot/../.."
Set-Location $root

if (-not $Repo) {
    $self = gh repo view --json nameWithOwner | ConvertFrom-Json
    if ($LASTEXITCODE) { throw 'Could not read this repository from GitHub.' }
    $owner = $self.nameWithOwner.Split('/')[0]
    $query = 'query($owner: String!) { repositoryOwner(login: $owner) { repositories(first: 100, ownerAffiliations: OWNER) {
        nodes { nameWithOwner isArchived rules: object(expression: "HEAD:AGENTS.md") { id } hooks: object(expression: "HEAD:.claude/hooks") { id } } } } }'
    $all = gh api graphql -f owner=$owner -f query=$query | ConvertFrom-Json
    if ($LASTEXITCODE) { throw "Could not list the repositories of $owner." }
    $Repo = ($all.data.repositoryOwner.repositories.nodes |
            Where-Object { ($_.rules -or $_.hooks) -and -not $_.isArchived -and $_.nameWithOwner -ne $self.nameWithOwner }).nameWithOwner
}
if (-not $Repo) { throw 'Found no projects to check.' }

$results = $Repo | ForEach-Object -ThrottleLimit 6 -Parallel {
    $name = $_
    $found = [Collections.Generic.List[string]]::new()

    function Get-Here([string]$Path) { (Get-Content -Raw "$using:root/$Path") -replace "`r", '' }
    # The file on the project's default branch, or $null when it has none.
    function Get-There([string]$Path) {
        $text = $data.($files.IndexOf($Path) -replace '^', 'f').text
        if ($null -ne $text) { $text -replace "`r", '' }
    }
    function Get-Shared([string]$Text) { ($Text -replace '(?m)^([A-Z]+_COMMAND)=.*$', '$1=').Trim() }
    function Get-Flat([string]$Text) { $Text -replace '\s+', ' ' }
    # "event: command" for each hook in a settings file, with its Windows command and
    # the tools it runs for.
    function Get-Hooks([string]$Text) {
        if (-not $Text) { return }
        foreach ($event in ($Text | ConvertFrom-Json).hooks.PSObject.Properties) {
            foreach ($entry in $event.Value) {
                foreach ($hook in $entry.hooks) { "$($event.Name): $($hook.command) | $($hook.commandWindows) | $($entry.matcher)" }
            }
        }
    }

    try {
        $release = 'version.sh', 'release-notes.sh', 'test-release-notes.sh', 'should-release.sh', 'test-should-release.sh' | ForEach-Object { ".github/scripts/$_" }
        $shared = 'CLAUDE.md', '.claude/hooks/setup.sh', '.claude/hooks/run-checks.sh', '.claude/hooks/test-hooks.sh'

        # Every file in one request: f0, f1, ... in the order of $files.
        $files = @($shared + $release + '.gitignore', '.claude/settings.json', '.codex/hooks.json', 'AGENTS.md')
        $objects = 0..($files.Count - 1) | ForEach-Object { "f${_}: object(expression: `"HEAD:$($files[$_])`") { ... on Blob { text } }" }
        $query = "query(`$owner: String!, `$name: String!) { repository(owner: `$owner, name: `$name) { defaultBranchRef { name branchProtectionRule { requiredStatusCheckContexts } } $objects } }"
        $reply = gh api graphql -f owner=$($name.Split('/')[0]) -f name=$($name.Split('/')[1]) -f query=$query 2>&1
        if ($LASTEXITCODE) { throw "Could not read the repository: $reply" }
        $data = ($reply | ConvertFrom-Json).data.repository
        $branch = $data.defaultBranchRef.name

        $expected = if ($null -ne (Get-There $release[0])) { $shared + $release } else { $shared }
        foreach ($path in $expected) {
            $there = Get-There $path
            if ($null -eq $there) { $found.Add("$path is missing") }
            elseif ((Get-Shared $there) -cne (Get-Shared (Get-Here $path))) { $found.Add("$path differs") }
        }

        $secrets = [regex]::Match((Get-Here '.gitignore'), '(?ms)^# Secrets.*?\n(.*?)(?=^#|\z)').Groups[1].Value
        if (-not $secrets) { throw "The template's .gitignore has no # Secrets section. Update check-projects.ps1." }
        $ignored = "$(Get-There '.gitignore')" -split "`n" | ForEach-Object Trim
        $lacks = $secrets -split "`n" | Where-Object { $_.Trim() -and $_.Trim() -notin $ignored }
        if ($lacks) { $found.Add(".gitignore lacks $($lacks -join ', ')") }

        $settings = Get-There '.claude/settings.json'
        $deny = if ($settings) { ($settings | ConvertFrom-Json).permissions.deny }
        $lacks = ((Get-Here '.claude/settings.json') | ConvertFrom-Json).permissions.deny | Where-Object { $_ -cnotin $deny }
        if ($lacks) { $found.Add(".claude/settings.json doesn't deny $($lacks -join ', ')") }

        foreach ($path in '.claude/settings.json', '.codex/hooks.json') {
            $theirs = @(Get-Hooks (Get-There $path))
            $lacks = Get-Hooks (Get-Here $path) | Where-Object { $_ -cnotin $theirs }
            if ($lacks) { $found.Add("$path has no hook for $(($lacks -replace ':.*?([\w.-]+\.sh).*', ' ($1)') -join ', ')") }
        }

        # Phrases from this template's AGENTS.md that hold in every project.
        $rules = Get-Flat "$(Get-There 'AGENTS.md')"
        foreach ($rule in 'Never commit to `main`', 'Merge only when the owner asks',
            'Never say a check passed without running it in this session',
            'first reproduce it with a', 'A change never loosens its own checks',
            'stop and ask the owner', 'run `/code-review high` once') {
            if (-not (Get-Flat (Get-Here 'AGENTS.md')).Contains($rule)) { throw "The template's AGENTS.md no longer says '$rule'. Update check-projects.ps1." }
            if (-not $rules.Contains($rule)) { $found.Add("AGENTS.md doesn't say '$rule'") }
        }

        $active = gh api "repos/$name/rules/branches/$branch" 2>&1
        if ($LASTEXITCODE) { throw "Could not read the rules of ${name}: $active" }
        $required = @(
            ($active | ConvertFrom-Json | Where-Object type -EQ 'required_status_checks').parameters.required_status_checks.context
            $data.defaultBranchRef.branchProtectionRule.requiredStatusCheckContexts # classic branch protection
        ) | Where-Object { $_ }
        if (-not $required) { $found.Add("$branch has no required checks") }

        $pulls = gh pr list -R $name --state merged --base $branch --limit 10 --json statusCheckRollup 2>&1
        if ($LASTEXITCODE) { throw "Could not read the pull requests of ${name}: $pulls" }
        $checks = @(($pulls | ConvertFrom-Json).statusCheckRollup | Where-Object { $_ -and $_.conclusion -ne 'SKIPPED' })
        if (-not $checks) { $found.Add('no checks ran on recent pull requests, so the required ones were not compared') }
        # Commit statuses have a context instead of a name. Only workflow jobs have a workflowName.
        $ran = $checks | ForEach-Object { $_.name ?? $_.context }
        $jobs = $checks | Where-Object workflowName | ForEach-Object name | Sort-Object -Unique
        foreach ($job in $jobs | Where-Object { $_ -notin $required }) { $found.Add("'$job' runs on pull requests but isn't required") }
        if ($checks) { foreach ($job in $required | Where-Object { $_ -notin $ran }) { $found.Add("'$job' is required but didn't run on recent pull requests") } }
    } catch { $found.Add("NOT FULLY CHECKED: $($_.Exception.Message)") }

    [pscustomobject]@{ Repo = $name; Found = $found }
}

foreach ($result in $results | Sort-Object Repo) {
    Write-Host "$($result.Repo): $(if ($result.Found.Count) { "$($result.Found.Count) to look at" } else { 'matches the template' })"
    $result.Found | ForEach-Object { Write-Host "  - $_" }
}
if ($results | Where-Object { $_.Found.Count }) { exit 1 }
