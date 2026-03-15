<#
.SYNOPSIS
    NanoForge Setup — Install NanoForge into the current project (Windows).
.DESCRIPTION
    Copies NanoForge agent files, skills, and wrappers into your project.
    Run from the NanoForge repository root, or pass -TargetDir.
#>
param(
    [string]$TargetDir = "."
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceDir = $scriptDir

Write-Host "NanoForge Setup" -ForegroundColor Cyan
Write-Host "Source: $sourceDir"
Write-Host "Target: $(Resolve-Path $TargetDir)"
Write-Host ""

# Files to copy
$items = @(
    @{ Src = "AGENTS.md"; Dst = "AGENTS.md" },
    @{ Src = "CLAUDE.md"; Dst = "CLAUDE.md" },
    @{ Src = ".github\agents"; Dst = ".github\agents" },
    @{ Src = ".github\skills"; Dst = ".github\skills" },
    @{ Src = ".github\prompts"; Dst = ".github\prompts" },
    @{ Src = ".cursor\rules"; Dst = ".cursor\rules" }
)

foreach ($item in $items) {
    $src = Join-Path $sourceDir $item.Src
    $dst = Join-Path $TargetDir $item.Dst

    if (-not (Test-Path $src)) {
        Write-Host "  SKIP: $($item.Src) (not found)" -ForegroundColor Yellow
        continue
    }

    $dstParent = Split-Path -Parent $dst
    if ($dstParent -and -not (Test-Path $dstParent)) {
        New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
    }

    if (Test-Path $src -PathType Container) {
        Copy-Item -Path $src -Destination $dst -Recurse -Force
        Write-Host "  OK: $($item.Src)/ -> $($item.Dst)/" -ForegroundColor Green
    } else {
        Copy-Item -Path $src -Destination $dst -Force
        Write-Host "  OK: $($item.Src) -> $($item.Dst)" -ForegroundColor Green
    }
}

Write-Host ""
Write-Host "NanoForge installed. Your agent will pick up the modes automatically." -ForegroundColor Green
Write-Host ""
Write-Host "Available modes: @vision, @architect, @sentinel, @ship, @qa, @retro" -ForegroundColor Cyan
Write-Host "Quick prompts:   /plan-review, /diff-review, /ship, /qa, /retro" -ForegroundColor Cyan
