<#
.SYNOPSIS
    NanoForge Retro — Git history analysis for Windows.
.DESCRIPTION
    Gathers commit data for a time period and outputs structured metrics.
#>
param(
    [int]$Days = 7,
    [string]$Since = "",
    [string]$Until = "",
    [switch]$Save
)

$ErrorActionPreference = "Stop"

# Determine date range
if ($Since) {
    $sinceArg = "--since=$Since"
} else {
    $sinceArg = "--since=$($Days) days ago"
}

$untilArg = if ($Until) { "--until=$Until" } else { "" }

$dateRange = if ($Since -and $Until) { "$Since to $Until" } else { "last $Days days" }

Write-Host "=== NanoForge Retro ===" -ForegroundColor Cyan
Write-Host "Period: $dateRange"
Write-Host ""

# Commits
$logArgs = @("log", "--oneline", $sinceArg)
if ($untilArg) { $logArgs += $untilArg }
$commits = & git @logArgs 2>$null
$commitCount = ($commits | Measure-Object).Count

Write-Host "--- Commits ---" -ForegroundColor Yellow
Write-Host "Total: $commitCount"
Write-Host ""

if ($commitCount -eq 0) {
    Write-Host "No commits in this period." -ForegroundColor Yellow
    exit 0
}

# Per-contributor breakdown
Write-Host "--- Contributors ---" -ForegroundColor Yellow
$shortlogArgs = @("shortlog", "-sn", $sinceArg)
if ($untilArg) { $shortlogArgs += $untilArg }
$contributors = & git @shortlogArgs 2>$null
$contributors | ForEach-Object { Write-Host "  $_" }
$contributorCount = ($contributors | Measure-Object).Count
Write-Host ""

# LOC changes
Write-Host "--- LOC Changes ---" -ForegroundColor Yellow
$diffstatArgs = @("diff", "--shortstat", $sinceArg)
if ($untilArg) { $diffstatArgs += $untilArg }

# Use log-based stat for accurate period measurement
$statArgs = @("log", "--shortstat", "--format=", $sinceArg)
if ($untilArg) { $statArgs += $untilArg }
$stats = & git @statArgs 2>$null | Where-Object { $_ -match "file" }

$totalInsertions = 0
$totalDeletions = 0
foreach ($line in $stats) {
    if ($line -match "(\d+) insertion") { $totalInsertions += [int]$Matches[1] }
    if ($line -match "(\d+) deletion") { $totalDeletions += [int]$Matches[1] }
}
Write-Host "  Added: +$totalInsertions"
Write-Host "  Removed: -$totalDeletions"
Write-Host "  Net: $(if ($totalInsertions - $totalDeletions -ge 0) {'+'})$($totalInsertions - $totalDeletions)"
Write-Host ""

# Test ratio
Write-Host "--- Test Ratio ---" -ForegroundColor Yellow
$allCommitHashes = & git log --format="%H" $sinceArg 2>$null
$testCommits = 0
foreach ($hash in $allCommitHashes) {
    $files = git diff-tree --no-commit-id --name-only -r --root $hash 2>&1
    if ($files -match "(test|spec|__tests__)") { $testCommits++ }
}
$testRatio = if ($commitCount -gt 0) { [math]::Round(($testCommits / $commitCount) * 100) } else { 0 }
Write-Host "  Commits touching tests: $testCommits / $commitCount ($testRatio%)"
Write-Host ""

# Fix ratio
Write-Host "--- Fix Ratio ---" -ForegroundColor Yellow
$fixLogArgs = @("log", "--oneline", "--grep=fix", "--grep=bug", "--regexp-ignore-case", $sinceArg)
if ($untilArg) { $fixLogArgs += $untilArg }
$fixCommits = (& git @fixLogArgs 2>$null | Measure-Object).Count
$fixRatio = if ($commitCount -gt 0) { [math]::Round(($fixCommits / $commitCount) * 100) } else { 0 }
Write-Host "  Fix/bug commits: $fixCommits / $commitCount ($fixRatio%)"
Write-Host ""

# Peak hours
Write-Host "--- Peak Hours ---" -ForegroundColor Yellow
$dates = & git log --format="%ai" $sinceArg 2>&1
$hourList = $dates | ForEach-Object {
    if ($_ -match "(\d{2}):\d{2}:\d{2}") { $Matches[1] }
}
$hourGroups = $hourList | Group-Object | Sort-Object Count -Descending | Select-Object -First 5
$hourGroups | ForEach-Object { Write-Host "  $($_.Name):00 - $($_.Count) commits" }
Write-Host ""

# Biggest ship (most files changed in a single commit)
Write-Host "--- Biggest Ship ---" -ForegroundColor Yellow
$biggestHash = ""
$biggestCount = 0
foreach ($hash in $allCommitHashes) {
    # --root handles root commits (no parent)
    $fileCount = (git diff-tree --no-commit-id --name-only -r --root $hash 2>&1 | Measure-Object).Count
    if ($fileCount -gt $biggestCount) {
        $biggestCount = $fileCount
        $biggestHash = $hash
    }
}
if ($biggestHash) {
    $biggestMsg = git log --format="%s" -1 $biggestHash
    Write-Host "  $biggestHash - $biggestCount files - $biggestMsg"
}

# Save JSON snapshot
if ($Save) {
    $snapshot = @{
        period = @{ start = (Get-Date).AddDays(-$Days).ToString("yyyy-MM-dd"); end = (Get-Date).ToString("yyyy-MM-dd") }
        commits = $commitCount
        contributors = $contributorCount
        loc_added = $totalInsertions
        loc_removed = $totalDeletions
        test_ratio = $testRatio / 100.0
        fix_ratio = $fixRatio / 100.0
    } | ConvertTo-Json -Depth 3

    $retroDir = ".nanoforge/retros"
    if (-not (Test-Path $retroDir)) { New-Item -ItemType Directory -Path $retroDir -Force | Out-Null }
    $filename = "$retroDir/retro-$(Get-Date -Format 'yyyy-MM-dd').json"
    $snapshot | Set-Content $filename
    Write-Host "`nSnapshot saved: $filename" -ForegroundColor Green
}
