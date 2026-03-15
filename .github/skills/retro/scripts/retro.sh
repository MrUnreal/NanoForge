#!/usr/bin/env bash
# NanoForge Retro — Git history analysis for Unix.
# Gathers commit data for a time period and outputs structured metrics.
set -euo pipefail

DAYS=7
SINCE=""
UNTIL=""
SAVE=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --days) DAYS="$2"; shift 2 ;;
        --since) SINCE="$2"; shift 2 ;;
        --until) UNTIL="$2"; shift 2 ;;
        --save) SAVE=true; shift ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

# Date range
if [ -n "$SINCE" ]; then
    SINCE_ARG="--since=$SINCE"
else
    SINCE_ARG="--since=${DAYS} days ago"
fi

UNTIL_ARG=""
[ -n "$UNTIL" ] && UNTIL_ARG="--until=$UNTIL"

if [ -n "$SINCE" ] && [ -n "$UNTIL" ]; then
    DATE_RANGE="$SINCE to $UNTIL"
else
    DATE_RANGE="last $DAYS days"
fi

echo -e "\033[36m=== NanoForge Retro ===\033[0m"
echo "Period: $DATE_RANGE"
echo ""

# Commits
COMMITS=$(git log --oneline $SINCE_ARG $UNTIL_ARG 2>/dev/null || true)
COMMIT_COUNT=$(echo "$COMMITS" | grep -c . || echo 0)

echo -e "\033[33m--- Commits ---\033[0m"
echo "Total: $COMMIT_COUNT"
echo ""

if [ "$COMMIT_COUNT" -eq 0 ]; then
    echo "No commits in this period."
    exit 0
fi

# Contributors
echo -e "\033[33m--- Contributors ---\033[0m"
CONTRIBUTORS=$(git shortlog -sn $SINCE_ARG $UNTIL_ARG 2>/dev/null || true)
echo "$CONTRIBUTORS" | sed 's/^/  /'
CONTRIBUTOR_COUNT=$(echo "$CONTRIBUTORS" | grep -c . || echo 0)
echo ""

# LOC changes
echo -e "\033[33m--- LOC Changes ---\033[0m"
STATS=$(git log --shortstat --format="" $SINCE_ARG $UNTIL_ARG 2>/dev/null || true)
INSERTIONS=$(echo "$STATS" | grep -oP '\d+(?= insertion)' | awk '{s+=$1} END {print s+0}')
DELETIONS=$(echo "$STATS" | grep -oP '\d+(?= deletion)' | awk '{s+=$1} END {print s+0}')
NET=$((INSERTIONS - DELETIONS))
echo "  Added: +$INSERTIONS"
echo "  Removed: -$DELETIONS"
echo "  Net: ${NET}"
echo ""

# Test ratio
echo -e "\033[33m--- Test Ratio ---\033[0m"
HASHES=$(git log --format="%H" $SINCE_ARG $UNTIL_ARG 2>/dev/null || true)
TEST_COMMITS=0
while IFS= read -r hash; do
    [ -z "$hash" ] && continue
    if git diff-tree --no-commit-id --name-only -r --root "$hash" 2>/dev/null | grep -qE '(test|spec|__tests__)'; then
        ((TEST_COMMITS++)) || true
    fi
done <<< "$HASHES"
if [ "$COMMIT_COUNT" -gt 0 ]; then
    TEST_RATIO=$((TEST_COMMITS * 100 / COMMIT_COUNT))
else
    TEST_RATIO=0
fi
echo "  Commits touching tests: $TEST_COMMITS / $COMMIT_COUNT ($TEST_RATIO%)"
echo ""

# Fix ratio
echo -e "\033[33m--- Fix Ratio ---\033[0m"
FIX_COMMITS=$(git log --oneline --grep="fix" --grep="bug" --regexp-ignore-case $SINCE_ARG $UNTIL_ARG 2>/dev/null | grep -c . || echo 0)
if [ "$COMMIT_COUNT" -gt 0 ]; then
    FIX_RATIO=$((FIX_COMMITS * 100 / COMMIT_COUNT))
else
    FIX_RATIO=0
fi
echo "  Fix/bug commits: $FIX_COMMITS / $COMMIT_COUNT ($FIX_RATIO%)"
echo ""

# Peak hours
echo -e "\033[33m--- Peak Hours ---\033[0m"
git log --format="%ai" $SINCE_ARG $UNTIL_ARG 2>/dev/null | grep -oP '\d{2}(?=:\d{2}:\d{2})' | sort | uniq -c | sort -rn | head -5 | while read count hour; do
    echo "  ${hour}:00 — ${count} commits"
done
echo ""

# Biggest ship
echo -e "\033[33m--- Biggest Ship ---\033[0m"
BIGGEST_HASH=""
BIGGEST_COUNT=0
while IFS= read -r hash; do
    [ -z "$hash" ] && continue
    FILE_COUNT=$(git diff-tree --no-commit-id --name-only -r --root "$hash" 2>/dev/null | wc -l)
    if [ "$FILE_COUNT" -gt "$BIGGEST_COUNT" ]; then
        BIGGEST_COUNT=$FILE_COUNT
        BIGGEST_HASH=$hash
    fi
done <<< "$HASHES"
if [ -n "$BIGGEST_HASH" ]; then
    BIGGEST_MSG=$(git log --format="%s" -1 "$BIGGEST_HASH")
    echo "  ${BIGGEST_HASH:0:8} — $BIGGEST_COUNT files — $BIGGEST_MSG"
fi

# Save snapshot
if [ "$SAVE" = true ]; then
    RETRO_DIR=".nanoforge/retros"
    mkdir -p "$RETRO_DIR"
    FILENAME="$RETRO_DIR/retro-$(date +%Y-%m-%d).json"
    cat > "$FILENAME" <<EOF
{
  "period": { "start": "$(date -d "$DAYS days ago" +%Y-%m-%d 2>/dev/null || date -v-${DAYS}d +%Y-%m-%d)", "end": "$(date +%Y-%m-%d)" },
  "commits": $COMMIT_COUNT,
  "contributors": $CONTRIBUTOR_COUNT,
  "loc_added": $INSERTIONS,
  "loc_removed": $DELETIONS,
  "test_ratio": $(awk "BEGIN {printf \"%.2f\", $TEST_RATIO/100}"),
  "fix_ratio": $(awk "BEGIN {printf \"%.2f\", $FIX_RATIO/100}")
}
EOF
    echo -e "\n\033[32mSnapshot saved: $FILENAME\033[0m"
fi
