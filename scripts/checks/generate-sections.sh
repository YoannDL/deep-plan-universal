#!/usr/bin/env bash
# Generate section files from index.md
# Usage: generate-sections.sh --planning-dir <dir> [--parallel] [--swarm-size <n>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Parse arguments
PLANNING_DIR=""
PARALLEL="false"
SWARM_SIZE=3

while [[ $# -gt 0 ]]; do
    case $1 in
        --planning-dir)
            PLANNING_DIR="$2"
            shift 2
            ;;
        --parallel)
            PARALLEL="true"
            shift
            ;;
        --swarm-size)
            SWARM_SIZE="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

if [ -z "$PLANNING_DIR" ]; then
    echo '{"success": false, "error": "No planning directory provided"}'
    exit 1
fi

INDEX_FILE="$PLANNING_DIR/sections/index.md"

if [ ! -f "$INDEX_FILE" ]; then
    echo '{"success": false, "error": "sections/index.md not found"}'
    exit 1
fi

# Parse SECTION_MANIFEST from index.md
# Format: <!-- SECTION_MANIFEST: ["section-01-*.md", "section-02-*.md", ...] -->
MANIFEST_LINE=$(grep -E '^<!-- SECTION_MANIFEST:' "$INDEX_FILE" || true)

if [ -z "$MANIFEST_LINE" ]; then
    echo '{"success": false, "error": "No SECTION_MANIFEST found in index.md"}'
    exit 1
fi

# Extract section filenames
SECTIONS=$(echo "$MANIFEST_LINE" | grep -oE 'section-[0-9]+-[^"]+\.md' || true)

if [ -z "$SECTIONS" ]; then
    echo '{"success": false, "error": "No sections found in manifest"}'
    exit 1
fi

# Count sections
SECTION_COUNT=$(echo "$SECTIONS" | wc -l)

# Generate prompt files for each section
mkdir -p "$PLANNING_DIR/sections/.prompts"

for section in $SECTIONS; do
    SECTION_NUM=$(echo "$section" | grep -oE '[0-9]+' | head -1)
    
    cat > "$PLANNING_DIR/sections/.prompts/$section.prompt" << EOF
# Section Writer Prompt: $section

You are writing an implementation section for a larger project.

## Context
- Read the main plan: $PLANNING_DIR/claude-plan.md
- Read the TDD plan: $PLANNING_DIR/claude-plan-tdd.md
- Read the section index: $PLANNING_DIR/sections/index.md

## Your Task
Write the complete content for: $section

This section should be:
- Self-contained (understandable without other sections)
- Include implementation details, code structure, and key logic
- Reference tests from claude-plan-tdd.md
- NOT include full implementations (save that for deep-implement)

## Output Format
Write the complete markdown content for this section file.
Save it to: $PLANNING_DIR/sections/$section

Do not include markdown code blocks around the output - write raw markdown.
EOF
done

# Output result
cat << EOF
{
    "success": true,
    "section_count": $SECTION_COUNT,
    "sections": $(echo "$SECTIONS" | jq -R . | jq -s .),
    "prompts_dir": "$PLANNING_DIR/sections/.prompts",
    "parallel": $PARALLEL,
    "swarm_size": $SWARM_SIZE
}
EOF
