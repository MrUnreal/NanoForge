#!/usr/bin/env bash
# NanoForge Ship — Unix release automation.
# Preflight checks, syncs with default branch, runs tests, and pushes.
set -euo pipefail

DRY_RUN=false
SKIP_TESTS=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=true; shift ;;
        --skip-tests) SKIP_TESTS=true; shift ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

step() { echo -e "\033[36m[$1]\033[0m $2"; }
warn() { echo -e "\033[33mWARN: $1\033[0m"; }
fail() { echo -e "\033[31mERROR: $1\033[0m"; exit 1; }

get_default_branch() {
    local remote_head
    remote_head=$(git remote show origin 2>/dev/null | grep "HEAD branch:" | sed 's/.*HEAD branch: //')
    if [ -n "$remote_head" ]; then echo "$remote_head"; return; fi
    if git branch -r | grep -q "origin/main"; then echo "main"; return; fi
    echo "master"
}

# Step 1: Preflight
step "1/7" "Preflight checks"
CURRENT_BRANCH=$(git branch --show-current)
DEFAULT_BRANCH=$(get_default_branch)
echo "  Branch: $CURRENT_BRANCH"
echo "  Default: $DEFAULT_BRANCH"

[ "$CURRENT_BRANCH" = "$DEFAULT_BRANCH" ] && fail "You are on the default branch ($DEFAULT_BRANCH). Switch to a feature branch first."

if [ -n "$(git status --porcelain)" ]; then
    warn "Uncommitted changes detected. Stashing..."
    git stash push -m "nanoforge-ship-autostash"
fi

# Step 2: Sync
step "2/7" "Syncing with $DEFAULT_BRANCH"
git fetch origin
if ! git rebase "origin/$DEFAULT_BRANCH"; then
    git rebase --abort 2>/dev/null || true
    fail "Rebase conflicts detected. Resolve manually."
fi
echo "  Synced successfully."

# Step 3: Lint & Build
step "3/7" "Lint & Build"
if [ -f "package.json" ]; then
    if grep -q '"lint"' package.json; then
        echo "  Running npm lint..."
        npm run lint || warn "Lint issues found."
    fi
    if grep -q '"build"' package.json; then
        echo "  Running npm build..."
        npm run build || fail "Build failed."
    fi
elif [ -f "Cargo.toml" ]; then
    echo "  Running cargo clippy..."
    cargo clippy -- -D warnings || warn "Clippy issues found."
    cargo build || fail "Build failed."
elif [ -f "Makefile" ]; then
    echo "  Running make..."
    make || fail "Build failed."
else
    echo "  No recognized build system. Skipping."
fi

# Step 4: Test
if [ "$SKIP_TESTS" = true ]; then
    step "4/7" "Tests SKIPPED (--skip-tests)"
else
    step "4/7" "Running tests"
    if [ -f "package.json" ] && grep -q '"test"' package.json; then
        npm test || fail "Tests failed. Aborting."
    elif [ -f "Cargo.toml" ]; then
        cargo test || fail "Tests failed. Aborting."
    elif [ -f "pytest.ini" ] || [ -f "pyproject.toml" ]; then
        python -m pytest || fail "Tests failed. Aborting."
    elif [ -f "Makefile" ] && grep -q "^test:" Makefile; then
        make test || fail "Tests failed. Aborting."
    else
        echo "  No recognized test runner. Skipping."
    fi
fi

if [ "$DRY_RUN" = true ]; then
    step "DRY RUN" "Stopping before push. All checks passed."
    exit 0
fi

# Step 5: Push
step "5/7" "Pushing to origin"
git push origin "$CURRENT_BRANCH" || fail "Push failed. You may need to force-push (requires user confirmation)."
echo "  Pushed successfully."

# Step 6 & 7
step "6/7" "PR creation delegated to agent (use gh pr create)"
COMMIT_COUNT=$(git rev-list --count "origin/$DEFAULT_BRANCH..$CURRENT_BRANCH")
step "7/7" "Ship complete for branch: $CURRENT_BRANCH"
echo ""
echo -e "\033[32mSummary:\033[0m"
echo "  Branch: $CURRENT_BRANCH"
echo "  Commits ahead: $COMMIT_COUNT"
echo "  Status: READY FOR PR"
