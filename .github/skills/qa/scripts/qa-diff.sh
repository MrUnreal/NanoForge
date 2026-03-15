#!/usr/bin/env bash
# NanoForge QA — Diff analysis for Unix.
# Analyzes git diff to identify affected files, routes, and components.
set -euo pipefail

BASE_BRANCH=""
FULL=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --full) FULL=true; shift ;;
        --base) BASE_BRANCH="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

get_default_branch() {
    if git remote | grep -q "origin"; then
        local remote_head
        remote_head=$(git remote show origin 2>/dev/null | grep "HEAD branch:" | sed 's/.*HEAD branch: //')
        if [ -n "$remote_head" ]; then echo "$remote_head"; return; fi
        if git branch -r 2>/dev/null | grep -qw "origin/main"; then echo "main"; return; fi
        if git branch -r 2>/dev/null | grep -qw "origin/master"; then echo "master"; return; fi
    fi
    # Fallback: local branches
    if git branch | grep -qw "main"; then echo "main"; return; fi
    if git branch | grep -qw "master"; then echo "master"; return; fi
    echo "main"
}

[ -z "$BASE_BRANCH" ] && BASE_BRANCH=$(get_default_branch)

if [ "$FULL" = true ]; then
    echo -e "\033[36m=== QA Full Mode ===\033[0m"
    echo "Enumerating all project surfaces..."
    echo ""

    # Route definitions
    echo -e "\033[33mFiles with route definitions:\033[0m"
    grep -rl "route\|path:\|href=" --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" . 2>/dev/null || echo "  (none found)"

    # API endpoints
    echo -e "\n\033[33mFiles with API endpoints:\033[0m"
    grep -rl "app\.\(get\|post\|put\|delete\|patch\)\|router\." --include="*.ts" --include="*.js" --include="*.py" . 2>/dev/null || echo "  (none found)"

    # Page directories
    for dir in pages app src/pages src/app src/routes; do
        if [ -d "$dir" ]; then
            echo -e "\n\033[33mPage directory: $dir\033[0m"
            find "$dir" -type f | head -50
        fi
    done
else
    # Determine compare ref (origin/ if remote exists, else local)
    HAS_REMOTE=false
    git remote | grep -q "origin" && HAS_REMOTE=true
    if [ "$HAS_REMOTE" = true ]; then
        COMPARE_REF="origin/$BASE_BRANCH"
    else
        COMPARE_REF="$BASE_BRANCH"
    fi

    echo -e "\033[36m=== QA Diff Mode ===\033[0m"
    echo "Comparing against: $COMPARE_REF"
    echo ""

    DIFF_STAT=$(git diff "$COMPARE_REF" --stat 2>/dev/null || true)
    if [ -z "$DIFF_STAT" ]; then
        echo -e "\033[32mNo differences found against $COMPARE_REF.\033[0m"
        exit 0
    fi

    echo -e "\033[33mChanged files:\033[0m"
    echo "$DIFF_STAT"
    echo ""

    CHANGED=$(git diff "$COMPARE_REF" --name-only 2>/dev/null)

    FRONTEND=0; BACKEND=0; TESTS=0; CONFIG=0; STYLES=0; SCRIPTS=0; DOCS=0; OTHER=0

    echo -e "\033[33mCategorized changes:\033[0m"
    while IFS= read -r file; do
        if echo "$file" | grep -qE '\.(test|spec)\.'; then
            ((TESTS++))
        elif echo "$file" | grep -qE '\.(tsx|jsx|vue|svelte|html)$'; then
            ((FRONTEND++))
        elif echo "$file" | grep -qE '\.(css|scss|less)$'; then
            ((STYLES++))
        elif echo "$file" | grep -qE '(api|server|controller|route|handler|middleware)'; then
            ((BACKEND++))
        elif echo "$file" | grep -qE '\.(json|yaml|yml|toml|env|config)$'; then
            ((CONFIG++))
        elif echo "$file" | grep -qE '\.(ps1|sh|bash|zsh|bat|cmd)$'; then
            ((SCRIPTS++))
        elif echo "$file" | grep -qE '\.(md|txt|rst|adoc)$'; then
            ((DOCS++))
        else
            ((OTHER++))
        fi
    done <<< "$CHANGED"

    [ "$FRONTEND" -gt 0 ] && echo "  Frontend: $FRONTEND files"
    [ "$BACKEND" -gt 0 ] && echo "  Backend: $BACKEND files"
    [ "$TESTS" -gt 0 ] && echo "  Tests: $TESTS files"
    [ "$CONFIG" -gt 0 ] && echo "  Config: $CONFIG files"
    [ "$STYLES" -gt 0 ] && echo "  Styles: $STYLES files"
    [ "$SCRIPTS" -gt 0 ] && echo "  Scripts: $SCRIPTS files"
    [ "$DOCS" -gt 0 ] && echo "  Docs: $DOCS files"
    [ "$OTHER" -gt 0 ] && echo "  Other: $OTHER files"

    TOTAL=$(echo "$CHANGED" | wc -l | tr -d ' ')
    echo -e "\n\033[32mTotal surfaces to test: $TOTAL files\033[0m"
fi
