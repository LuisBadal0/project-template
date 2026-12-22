#Requires -Version 7.3
# Tests check-projects.ps1 on made-up projects, with a fake gh that reads them from a
# folder. Usage, from the repository root: pwsh .github/scripts/test-check-projects.ps1
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$tmp = Join-Path ([IO.Path]::GetTempPath()) "check-projects-$PID"
$failures = 0

New-Item -ItemType Directory "$tmp/bin", "$tmp/repos/test" | Out-Null
$env:FAKE_REPOS = "$tmp/repos"
$env:PATH = "$tmp/bin$([IO.Path]::PathSeparator)$env:PATH"
Set-Content "$tmp/bin/gh.ps1" @'
$line = $args -join ' '
$name = [regex]::Match($line, 'test/[\w-]+').Value
if ($line -match '^repo view') { '{"nameWithOwner":"test/template"}' }
elseif ($line -match 'repositoryOwner') {
    $nodes = Get-ChildItem "$env:FAKE_REPOS/test" | ForEach-Object { @{ nameWithOwner = "test/$($_.Name)"; isArchived = $false; rules = @{ id = 1 }; hooks = $null } }
    @{ data = @{ repositoryOwner = @{ repositories = @{ nodes = @($nodes) } } } } | ConvertTo-Json -Depth 9
} elseif ($line -match '^api graphql') {
    $repo = "$env:FAKE_REPOS/test/$([regex]::Match($line, 'name=([\w-]+)').Groups[1].Value)"
    if (-not (Test-Path $repo)) { 'gh: Could not resolve to a Repository'; exit 1 }
    $data = @{ defaultBranchRef = @{ name = 'main'; branchProtectionRule = $null } }
    foreach ($file in [regex]::Matches($line, '(f\d+): object\(expression: "HEAD:(.+?)"\)')) {
        $path = "$repo/$($file.Groups[2].Value)"
        $data[$file.Groups[1].Value] = if (Test-Path $path) { @{ text = Get-Content -Raw $path } }
    }
    @{ data = @{ repository = $data } } | ConvertTo-Json -Depth 9
} elseif ($line -match 'rules/branches/main') { Get-Content -Raw "$env:FAKE_REPOS/$name/rules.json" }
elseif ($line -match '^pr list') { Get-Content -Raw "$env:FAKE_REPOS/$name/pulls.json" }
else { "unexpected: gh $line"; exit 1 }
exit 0
'@

# A project with the template's files, these required checks, and these workflow jobs on
# its last pull request, next to a check from another app.
function New-Project([string]$Name, [string[]]$Required, [string[]]$Jobs) {
    $repo = "$tmp/repos/test/$Name"
    New-Item -ItemType Directory $repo | Out-Null
    Push-Location $root
    foreach ($file in git ls-files -- '*.md' .gitignore .claude .codex .github/scripts) {
        New-Item -ItemType Directory -Force (Split-Path "$repo/$file") | Out-Null
        Copy-Item $file "$repo/$file"
    }
    Pop-Location
    Edit-File $Name '.claude/hooks/run-checks.sh' '(?m)^CHECK_COMMAND=.*' 'CHECK_COMMAND="npm test"'
    $rules = if ($Required) { @{ type = 'required_status_checks'; parameters = @{ required_status_checks = @($Required | ForEach-Object { @{ context = $_ } }) } } }
    ConvertTo-Json -Depth 9 @($rules | Where-Object { $_ }) | Set-Content "$repo/rules.json"
    $checks = $Jobs | ForEach-Object { @{ name = $_; workflowName = 'CI'; conclusion = 'SUCCESS' } }
    $pulls = if ($Jobs) { @{ statusCheckRollup = @($checks) + @{ name = 'Other app'; workflowName = ''; conclusion = 'SUCCESS' } + @{ context = 'a status'; state = 'SUCCESS' } } }
    ConvertTo-Json -Depth 9 @($pulls | Where-Object { $_ }) | Set-Content "$repo/pulls.json"
}
function Edit-File([string]$Name, [string]$Path, [string]$Pattern, [string]$New) {
    $file = "$tmp/repos/test/$Name/$Path"
    $text = Get-Content -Raw $file
    if ($text -notmatch $Pattern) { throw "$Path has no '$Pattern'" }
    [IO.File]::WriteAllText($file, ($text -replace $Pattern, $New))
}
function Test-Report([string]$What, [string[]]$Arguments, [int]$ExitCode, [string[]]$Expected) {
    $output = pwsh -NoProfile -File "$PSScriptRoot/check-projects.ps1" @Arguments 2>&1 | ForEach-Object { "$_".TrimEnd() }
    if ($LASTEXITCODE -eq $ExitCode -and ($output -join "`n") -ceq ($Expected -join "`n")) { Write-Host "ok   $What"; return }
    Write-Host "FAIL ${What}: exit $LASTEXITCODE`n$($output -join "`n")"
    $script:failures++
}

try {
    New-Project same -Required version, build, 'Other app', 'a status' -Jobs version, build
    New-Project drifted -Required build, old -Jobs build, test
    Remove-Item "$tmp/repos/test/drifted/.claude/hooks/test-hooks.sh", "$tmp/repos/test/drifted/.github/scripts/version.sh"
    Edit-File drifted '.claude/hooks/run-checks.sh' 'MAX_ROUNDS=3' 'MAX_ROUNDS=9'
    Edit-File drifted '.gitignore' '\*\.pem\r?\n' ''
    Edit-File drifted '.claude/settings.json' '"Bash\(rm -rf\*\)"' '"Bash(other)"'
    Edit-File drifted '.codex/hooks.json' '"Stop"' '"Other"'
    Edit-File drifted 'AGENTS.md' 'never loosens its own' 'never edits its own'
    New-Project unprotected
    Remove-Item "$tmp/repos/test/unprotected/.github/scripts/should-release.sh"
    Edit-File unprotected '.codex/hooks.json' '"commandWindows": "[^\n]*run-checks.sh[^\n]*\n' ''

    $drifted = @(
        'test/drifted: 8 to look at'
        '  - .claude/hooks/run-checks.sh differs'
        '  - .claude/hooks/test-hooks.sh is missing'
        '  - .gitignore lacks *.pem'
        "  - .claude/settings.json doesn't deny Bash(rm -rf*)"
        '  - .codex/hooks.json has no hook for Stop (run-checks.sh)'
        "  - AGENTS.md doesn't say 'A change never loosens its own checks'"
        "  - 'test' runs on pull requests but isn't required"
        "  - 'old' is required but didn't run on recent pull requests"
    )
    $unprotected = @(
        'test/unprotected: 4 to look at'
        '  - .github/scripts/should-release.sh is missing'
        '  - .codex/hooks.json has no hook for Stop (run-checks.sh)'
        '  - main has no required checks'
        '  - no checks ran on recent pull requests, so the required ones were not compared'
    )
    Test-Report 'says nothing about a project that matches' @('-Repo', 'test/same') 0 @('test/same: matches the template')
    Test-Report 'finds every project and what drifted' @() 1 ($drifted + 'test/same: matches the template' + $unprotected)
    Test-Report 'has no opinion on release scripts in a project without releases' @('-Repo', 'test/drifted') 1 $drifted
    Test-Report 'says which repository it could not read' @('-Repo', 'test/none') 1 @(
        'test/none: 1 to look at', '  - NOT FULLY CHECKED: Could not read the repository: gh: Could not resolve to a Repository')
} finally { Remove-Item -Recurse -Force $tmp }
if ($failures) { Write-Host "$failures failed"; exit 1 }
exit 0 # not the exit code of the last check-projects.ps1
