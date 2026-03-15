<#
.SYNOPSIS
    NanoForge QA — Diff analysis for Windows.
.DESCRIPTION
    Analyzes git diff to identify affected files, routes, and components.
    Outputs a structured list of surfaces to test.
#>
param(
    [string]$BaseBranch = "",
    [switch]$Full
)

$ErrorActionPreference = "Stop"

function Get-DefaultBranch {
    $hasRemote = git remote 2>&1 | Select-String "origin"
    if ($hasRemote) {
        $remote = $null
        try { $remote = git remote show origin | Select-String "HEAD branch:" } catch {}
        if ($remote) {
            return ($remote -replace ".*HEAD branch:\s*", "").Trim()
        }
    }
    # Fallback: local branches
    $local = (git branch) -join "`n"
    if ($local -match "main") { return "main" }
    if ($local -match "master") { return "master" }
    return "main"
}

if (-not $BaseBranch) {
    $BaseBranch = Get-DefaultBranch
}

if ($Full) {
    Write-Host "=== QA Full Mode ===" -ForegroundColor Cyan
    Write-Host "Enumerating all project surfaces..."
    Write-Host ""

    # Look for route definitions
    $routeFiles = @()
    $routeFiles += Get-ChildItem -Recurse -Include "*.ts","*.tsx","*.js","*.jsx" -ErrorAction SilentlyContinue |
        Select-String -Pattern "route|path:|href=" -List |
        Select-Object -ExpandProperty Path -Unique

    if ($routeFiles.Count -gt 0) {
        Write-Host "Files with route definitions:" -ForegroundColor Yellow
        $routeFiles | ForEach-Object { Write-Host "  $_" }
    }

    # Look for API endpoints
    $apiFiles = Get-ChildItem -Recurse -Include "*.ts","*.js","*.py","*.rs" -ErrorAction SilentlyContinue |
        Select-String -Pattern "app\.(get|post|put|delete|patch)|@(Get|Post|Put|Delete|Patch)|router\." -List |
        Select-Object -ExpandProperty Path -Unique

    if ($apiFiles.Count -gt 0) {
        Write-Host "`nFiles with API endpoints:" -ForegroundColor Yellow
        $apiFiles | ForEach-Object { Write-Host "  $_" }
    }

    # Look for page components (Next.js, Nuxt, etc.)
    $pagesDirs = @("pages", "app", "src/pages", "src/app", "src/routes")
    foreach ($dir in $pagesDirs) {
        if (Test-Path $dir) {
            Write-Host "`nPage directory found: $dir" -ForegroundColor Yellow
            Get-ChildItem -Path $dir -Recurse -File | ForEach-Object { Write-Host "  $($_.FullName)" }
        }
    }
} else {
    # Determine compare ref (origin/branch if remote exists, else local branch)
    $hasRemote = git remote 2>&1 | Select-String "origin"
    $compareRef = if ($hasRemote) { "origin/$BaseBranch" } else { $BaseBranch }

    Write-Host "=== QA Diff Mode ===" -ForegroundColor Cyan
    Write-Host "Comparing against: $compareRef"
    Write-Host ""

    $diffStat = git diff $compareRef --stat
    if (-not $diffStat) {
        Write-Host "No differences found against $compareRef." -ForegroundColor Green
        exit 0
    }

    Write-Host "Changed files:" -ForegroundColor Yellow
    Write-Host $diffStat
    Write-Host ""

    # Categorize changes
    $changedFiles = git diff $compareRef --name-only

    $categories = @{
        "Frontend" = @()
        "Backend" = @()
        "Tests" = @()
        "Config" = @()
        "Styles" = @()
        "Scripts" = @()
        "Docs" = @()
        "Other" = @()
    }

    foreach ($file in $changedFiles) {
        if ($file -match "\.(test|spec)\." -or $file -match "__tests__") {
            $categories["Tests"] += $file
        } elseif ($file -match "\.(tsx|jsx|vue|svelte|html)$") {
            $categories["Frontend"] += $file
        } elseif ($file -match "\.(css|scss|less|styled)") {
            $categories["Styles"] += $file
        } elseif ($file -match "(api|server|controller|route|handler|middleware)") {
            $categories["Backend"] += $file
        } elseif ($file -match "\.(json|yaml|yml|toml|env|config)") {
            $categories["Config"] += $file
        } elseif ($file -match "\.(ps1|sh|bash|zsh|bat|cmd)$") {
            $categories["Scripts"] += $file
        } elseif ($file -match "\.(md|txt|rst|adoc)$") {
            $categories["Docs"] += $file
        } else {
            $categories["Other"] += $file
        }
    }

    Write-Host "Categorized changes:" -ForegroundColor Yellow
    foreach ($cat in $categories.GetEnumerator()) {
        if ($cat.Value.Count -gt 0) {
            Write-Host "  $($cat.Key): $($cat.Value.Count) files" -ForegroundColor Cyan
            $cat.Value | ForEach-Object { Write-Host "    $_" }
        }
    }

    $totalChanged = ($changedFiles | Measure-Object).Count
    Write-Host "`nSurfaces to test: $totalChanged files across $((($categories.GetEnumerator() | Where-Object { $_.Value.Count -gt 0 }) | Measure-Object).Count) categories" -ForegroundColor Green
}
