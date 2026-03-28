#!/usr/bin/env bash
# Setup planning session for deep-plan
# Usage: setup.sh --file <spec.md> [--review-mode <mode>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Parse arguments
SPEC_FILE=""
REVIEW_MODE="external_llm"
FORCE="false"

while [[ $# -gt 0 ]]; do
    case $1 in
        --file)
            SPEC_FILE="$2"
            shift 2
            ;;
        --review-mode)
            REVIEW_MODE="$2"
            shift 2
            ;;
        --force)
            FORCE="true"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Validate spec file
if [ -z "$SPEC_FILE" ]; then
    echo '{"success": false, "error": "No spec file provided. Use --file <path>"}'
    exit 1
fi

if [ ! -f "$SPEC_FILE" ]; then
    echo "{\"success\": false, \"error\": \"Spec file not found: $SPEC_FILE\"}"
    exit 1
fi

# Check if file is empty
if [ ! -s "$SPEC_FILE" ]; then
    echo '{"success": false, "error": "Spec file is empty"}'
    exit 1
fi

# Determine planning directory
PLANNING_DIR=$(dirname "$(realpath "$SPEC_FILE")")
mkdir -p "$PLANNING_DIR/sections"

# Check for existing session
MODE="new"
RESUME_FROM=1

if [ -f "$PLANNING_DIR/deep_plan_config.json" ]; then
    MODE="resume"
    
    # Determine resume point based on existing files
    if [ -f "$PLANNING_DIR/sections/index.md" ]; then
        RESUME_FROM=10
    elif [ -f "$PLANNING_DIR/claude-plan-tdd.md" ]; then
        RESUME_FROM=9
    elif [ -f "$PLANNING_DIR/claude-plan.md" ]; then
        RESUME_FROM=6
    elif [ -f "$PLANNING_DIR/claude-spec.md" ]; then
        RESUME_FROM=5
    elif [ -f "$PLANNING_DIR/claude-interview.md" ]; then
        RESUME_FROM=4
    elif [ -f "$PLANNING_DIR/claude-research.md" ]; then
        RESUME_FROM=3
    fi
fi

# Create/update config
CONFIG_FILE="$PLANNING_DIR/deep_plan_config.json"
cat > "$CONFIG_FILE" << EOF
{
    "plugin_root": "$PLUGIN_ROOT",
    "planning_dir": "$PLANNING_DIR",
    "initial_file": "$(realpath "$SPEC_FILE")",
    "mode": "$MODE",
    "review_mode": "$REVIEW_MODE",
    "resume_from_step": $RESUME_FROM,
    "created_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "updated_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

# Output result
cat << EOF
{
    "success": true,
    "mode": "$MODE",
    "planning_dir": "$PLANNING_DIR",
    "initial_file": "$(realpath "$SPEC_FILE")",
    "resume_from_step": $RESUME_FROM,
    "review_mode": "$REVIEW_MODE"
}
EOF
