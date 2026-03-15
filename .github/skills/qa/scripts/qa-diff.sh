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
    local remote_head
    remote_head=$(git remote show origin 2>/dev/null | grep "HEAD branch:" | sed 's/.*HEAD branch: //')
    if [ -n "$remote_head" ]; then echo "$remote_head"; return; fi
    if git branch -r | grep -q "origin/main"; then echo "main"; return; fi
    echo "master"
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
    echo -e "\033[36m=== QA Diff Mode ===\033[0m"
    echo "Comparing against: origin/$BASE_BRANCH"
    echo ""

    DIFF_STAT=$(git diff "origin/$BASE_BRANCH" --stat 2>/dev/null || true)
    if [ -z "$DIFF_STAT" ]; then
        echo -e "\033[32mNo differences found against origin/$BASE_BRANCH.\033[0m"
        exit 0
    fi

    echo -e "\033[33mChanged files:\033[0m"
    echo "$DIFF_STAT"
    echo ""

    CHANGED=$(git diff "origin/$BASE_BRANCH" --name-only 2>/dev/null)

    FRONTEND=0; BACKEND=0; TESTS=0; CONFIG=0; STYLES=0; OTHER=0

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
        else
            ((OTHER++))
        fi
    done <<< "$CHANGED"

    [ "$FRONTEND" -gt 0 ] && echo "  Frontend: $FRONTEND files"
    [ "$BACKEND" -gt 0 ] && echo "  Backend: $BACKEND files"
    [ "$TESTS" -gt 0 ] && echo "  Tests: $TESTS files"
    [ "$CONFIG" -gt 0 ] && echo "  Config: $CONFIG files"
    [ "$STYLES" -gt 0 ] && echo "  Styles: $STYLES files"
    [ "$OTHER" -gt 0 ] && echo "  Other: $OTHER files"

    TOTAL=$(echo "$CHANGED" | wc -l | tr -d ' ')
    echo -e "\n\033[32mTotal surfaces to test: $TOTAL files\033[0m"
fi
