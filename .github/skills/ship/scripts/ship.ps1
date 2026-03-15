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

# Track stash state for cleanup
$script:didStash = $false

function Restore-Stash {
    if ($script:didStash) {
        Write-Host "  Restoring stashed changes..." -ForegroundColor Yellow
        git stash pop 2>&1 | Out-Null
        $script:didStash = $false
    }
}

function Exit-Ship([int]$code) {
    Restore-Stash
    exit $code
}

function Write-Step($step, $msg) {
    Write-Host "[$step] $msg" -ForegroundColor Cyan
}

function Get-DefaultBranch {
    $hasRemote = git remote 2>&1 | Select-String "origin"
    if ($hasRemote) {
        try {
            $remote = git remote show origin 2>&1 | Select-String "HEAD branch:"
            if ($remote) {
                return ($remote -replace ".*HEAD branch:\s*", "").Trim()
            }
        } catch {}
        $branches = (git branch -r 2>&1) -join "`n"
        if ($branches -match "origin/main\b") { return "main" }
        if ($branches -match "origin/master\b") { return "master" }
    }
    # Fallback: check local branches
    $local = (git branch) -join "`n"
    if ($local -match "\bmain\b") { return "main" }
    if ($local -match "\bmaster\b") { return "master" }
    return "main"
}

# Step 1: Preflight
Write-Step "1/7" "Preflight checks"
$currentBranch = git branch --show-current

if (-not $currentBranch) {
    Write-Host "ERROR: Detached HEAD state. Check out a branch first." -ForegroundColor Red
    exit 1
}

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
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to stash changes." -ForegroundColor Red
        exit 1
    }
    $script:didStash = $true
}

# Step 2: Sync
Write-Step "2/7" "Syncing with $defaultBranch"
$hasRemote = git remote 2>&1 | Select-String "origin"
if ($hasRemote) {
    git fetch origin 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "WARN: git fetch failed. Continuing with local state." -ForegroundColor Yellow
    }
    git rebase "origin/$defaultBranch" 2>&1
} else {
    Write-Host "  No remote 'origin' found. Rebasing onto local $defaultBranch." -ForegroundColor Yellow
    git rebase $defaultBranch 2>&1
}
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Rebase conflicts detected. Resolve manually." -ForegroundColor Red
    git rebase --abort 2>&1 | Out-Null
    Exit-Ship 1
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
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Build failed." -ForegroundColor Red; Exit-Ship 1 }
    }
} elseif (Test-Path "Cargo.toml") {
    Write-Host "  Running cargo clippy..."
    cargo clippy -- -D warnings 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Host "WARN: Clippy issues found." -ForegroundColor Yellow }
    cargo build 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Build failed." -ForegroundColor Red; Exit-Ship 1 }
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
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Tests failed. Aborting." -ForegroundColor Red; Exit-Ship 1 }
    } elseif ((Test-Path "pytest.ini") -or (Test-Path "pyproject.toml")) {
        python -m pytest
        if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: Tests failed. Aborting." -ForegroundColor Red; Exit-Ship 1 }
    } else { Write-Host "  No recognized test runner. Skipping." }
}

if ($DryRun) {
    Write-Step "DRY RUN" "Stopping before push. All checks passed."
    Exit-Ship 0
}

# Step 5: Push
Write-Step "5/7" "Pushing to origin"
if ($hasRemote) {
    git push origin $currentBranch 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Push failed. You may need to force-push (requires user confirmation)." -ForegroundColor Red
        Exit-Ship 1
    }
    Write-Host "  Pushed successfully."
} else {
    Write-Host "  No remote 'origin'. Skipping push." -ForegroundColor Yellow
}

# Step 6 & 7: PR creation is handled by the agent (gh CLI or API)
Write-Step "6/7" "PR creation delegated to agent (use gh pr create)"
Write-Step "7/7" "Ship complete for branch: $currentBranch"
$commitCount = git rev-list --count "$defaultBranch..$currentBranch"
Write-Host "`nSummary:" -ForegroundColor Green
Write-Host "  Branch: $currentBranch"
Write-Host "  Commits ahead: $commitCount"
Write-Host "  Status: READY FOR PR"
