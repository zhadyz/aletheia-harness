#!/usr/bin/env bash
# Install Aletheia skill to Claude Code global skills directory

set -e

SKILL_DIR="$HOME/.claude/skills/aletheia"

if [ -d "$SKILL_DIR" ]; then
    echo "Aletheia skill already exists at $SKILL_DIR"
    read -p "Overwrite? [y/N] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Aborted."
        exit 0
    fi
    rm -rf "$SKILL_DIR"
fi

# Get the directory where this script lives
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Copy skill files
mkdir -p "$SKILL_DIR"
cp "$SCRIPT_DIR/SKILL.md" "$SKILL_DIR/SKILL.md"
cp "$SCRIPT_DIR/evaluator.md" "$SKILL_DIR/evaluator.md"
cp "$SCRIPT_DIR/planner.md" "$SKILL_DIR/planner.md"

echo "Aletheia skill installed to $SKILL_DIR"
echo ""
echo "Usage in Claude Code:"
echo "  /aletheia Build a rate limiter middleware for Fastify"
echo "  /aletheia review src/routes/auth.ts"
echo "  /aletheia architect Design a webhook processing system"
echo "  /aletheia quick Fix the N+1 query in the dashboard"
