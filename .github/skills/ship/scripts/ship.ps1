<#
.SYNOPSIS
    NanoForge Ship — Windows release automation.
.DESCRIPTION
    Preflight checks, syncs with default branch, runs tests, and pushes.
    Designed to be called by the Ship agent mode.
#>
param(
    [switch]$DryRun,
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"

function Write-Step($step, $msg) {
    Write-Host "[$step] $msg" -ForegroundColor Cyan
}

function Get-DefaultBranch {
    $remote = git remote show origin 2>$null | Select-String "HEAD branch:"
    if ($remote) {
        return ($remote -replace ".*HEAD branch:\s*", "").Trim()
    }
    # Fallback: check for main or master
    $branches = git branch -r 2>$null
    if ($branches -match "origin/main") { return "main" }
    if ($branches -match "origin/master") { return "master" }
    return "main"
}

# Step 1: Preflight
Write-Step "1/7" "Preflight checks"
$currentBranch = git branch --show-current
$defaultBranch = Get-DefaultBranch
$status = git status --porcelain

Write-Host "  Branch: $currentBranch"
Write-Host "  Default: $defaultBranch"

if ($currentBranch -eq $defaultBranch) {
    Write-Host "ERROR: You are on the default branch ($defaultBranch). Switch to a feature branch first." -ForegroundColor Red
    exit 1
}

if ($status) {
    Write-Host "  Uncommitted changes detected:" -ForegroundColor Yellow
    Write-Host $status
    Write-Host "  Stashing changes..." -ForegroundColor Yellow
    git stash push -m "nanoforge-ship-autostash"
}

# Step 2: Sync
Write-Step "2/7" "Syncing with $defaultBranch"
git fetch origin
$rebaseResult = git rebase "origin/$defaultBranch" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Rebase conflicts detected. Resolve manually." -ForegroundColor Red
    git rebase --abort 2>$null
    exit 1
}
Write-Host "  Synced successfully."

# Step 3: Lint & Build
Write-Step "3/7" "Lint & Build"
if (Test-Path "package.json") {
    $pkg = Get-Content "package.json" | ConvertFrom-Json
    if ($pkg.scripts.lint) {
        Write-Host "  Running npm lint..."
        npm run lint
        if ($LASTEXITCODE -ne 0) { Write-Host "WARN: Lint issues found." -ForegroundColor Yellow }
    }
    if ($pkg.scripts.build) {
        Write-Host "  Running npm build..."
        npm run build
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Build failed." -ForegroundColor Red; exit 1 }
    }
} elseif (Test-Path "Cargo.toml") {
    Write-Host "  Running cargo clippy..."
    cargo clippy -- -D warnings 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Host "WARN: Clippy issues found." -ForegroundColor Yellow }
    cargo build 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Build failed." -ForegroundColor Red; exit 1 }
} else {
    Write-Host "  No recognized build system. Skipping."
}

# Step 4: Test
if ($SkipTests) {
    Write-Step "4/7" "Tests SKIPPED (--SkipTests)"
} else {
    Write-Step "4/7" "Running tests"
    if (Test-Path "package.json") {
        $pkg = Get-Content "package.json" | ConvertFrom-Json
        if ($pkg.scripts.test) {
            npm test
            if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Tests failed. Aborting." -ForegroundColor Red; exit 1 }
        } else { Write-Host "  No test script found." }
    } elseif (Test-Path "Cargo.toml") {
        cargo test 2>&1
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Tests failed. Aborting." -ForegroundColor Red; exit 1 }
    } elseif (Test-Path "pytest.ini" -or Test-Path "pyproject.toml") {
        python -m pytest
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Tests failed. Aborting." -ForegroundColor Red; exit 1 }
    } else { Write-Host "  No recognized test runner. Skipping." }
}

if ($DryRun) {
    Write-Step "DRY RUN" "Stopping before push. All checks passed."
    exit 0
}

# Step 5: Push
Write-Step "5/7" "Pushing to origin"
git push origin $currentBranch 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Push failed. You may need to force-push (requires user confirmation)." -ForegroundColor Red
    exit 1
}
Write-Host "  Pushed successfully."

# Step 6 & 7: PR creation is handled by the agent (gh CLI or API)
Write-Step "6/7" "PR creation delegated to agent (use gh pr create)"
Write-Step "7/7" "Ship complete for branch: $currentBranch"
$commitCount = git rev-list --count "origin/$defaultBranch..$currentBranch"
Write-Host "`nSummary:" -ForegroundColor Green
Write-Host "  Branch: $currentBranch"
Write-Host "  Commits ahead: $commitCount"
Write-Host "  Status: READY FOR PR"
