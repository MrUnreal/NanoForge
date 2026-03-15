#!/usr/bin/env bash
# NanoForge Setup — Install NanoForge into the current project (Unix).
# Copies agent files, skills, and wrappers into your project.
# Run from the NanoForge repository root, or pass a target directory.
set -euo pipefail

TARGET_DIR="${1:-.}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE_DIR="$SCRIPT_DIR"

echo "NanoForge Setup"
echo "Source: $SOURCE_DIR"
echo "Target: $(cd "$TARGET_DIR" && pwd)"
echo ""

copy_item() {
    local src="$SOURCE_DIR/$1"
    local dst="$TARGET_DIR/$2"

    if [ ! -e "$src" ]; then
        echo "  SKIP: $1 (not found)"
        return
    fi

    mkdir -p "$(dirname "$dst")"

    if [ -d "$src" ]; then
        cp -r "$src" "$dst"
        echo "  OK: $1/ -> $2/"
    else
        cp "$src" "$dst"
        echo "  OK: $1 -> $2"
    fi
}

copy_item "AGENTS.md" "AGENTS.md"
copy_item "CLAUDE.md" "CLAUDE.md"
copy_item ".github/agents" ".github/agents"
copy_item ".github/skills" ".github/skills"
copy_item ".github/prompts" ".github/prompts"
copy_item ".cursor/rules" ".cursor/rules"

echo ""
echo "NanoForge installed. Your agent will pick up the modes automatically."
echo ""
echo "Available modes: @vision, @architect, @sentinel, @ship, @qa, @retro"
echo "Quick prompts:   /plan-review, /diff-review, /ship, /qa, /retro"
