#!/usr/bin/env bash
# Write one prompt file per section listed in sections/index.md.
# Prints a JSON result on stdout. Exits 1 on error.
#
# Usage: generate-sections.sh --planning-dir <dir> [--parallel] [--swarm-size <1-20>]
#
# index.md must contain a manifest line such as:
#   <!-- SECTION_MANIFEST: ["section-01-setup.md", "section-02-core.md"] -->
# Only names matching section-NN-<letters, digits, . _ ->.md are accepted, so a
# manifest cannot make this script write outside sections/.prompts/.

set -euo pipefail

fail() {
    if command -v jq >/dev/null 2>&1; then
        jq -n --arg error "$1" '{success: false, error: $error}'
    else
        echo '{"success": false, "error": "jq not installed"}'
    fi
    exit 1
}

command -v jq >/dev/null 2>&1 || fail "jq not installed"

PLANNING_DIR=""
PARALLEL="false"
SWARM_SIZE=3

while [ "$#" -gt 0 ]; do
    case "$1" in
        --planning-dir)
            [ "$#" -ge 2 ] || fail "--planning-dir needs a value"
            PLANNING_DIR="$2"
            shift 2
            ;;
        --parallel)
            PARALLEL="true"
            shift
            ;;
        --swarm-size)
            [ "$#" -ge 2 ] || fail "--swarm-size needs a value"
            SWARM_SIZE="$2"
            shift 2
            ;;
        *)
            fail "Unknown option: $1"
            ;;
    esac
done

if [[ ! "$SWARM_SIZE" =~ ^[0-9]+$ ]] || [ "$SWARM_SIZE" -lt 1 ] || [ "$SWARM_SIZE" -gt 20 ]; then
    fail "--swarm-size must be an integer between 1 and 20"
fi
[ -n "$PLANNING_DIR" ] || fail "No planning directory provided"
[ -d "$PLANNING_DIR" ] || fail "Planning directory not found: $PLANNING_DIR"
PLANNING_DIR="$(cd "$PLANNING_DIR" && pwd -P)"

INDEX_FILE="$PLANNING_DIR/sections/index.md"
[ -f "$INDEX_FILE" ] || fail "sections/index.md not found"

MANIFEST_LINE="$(grep -m1 -E '^<!-- SECTION_MANIFEST:' "$INDEX_FILE" || true)"
[ -n "$MANIFEST_LINE" ] || fail "No SECTION_MANIFEST found in index.md"

MANIFEST_JSON="${MANIFEST_LINE#*SECTION_MANIFEST:}"
MANIFEST_JSON="${MANIFEST_JSON%%-->*}"
NAMES="$(printf '%s' "$MANIFEST_JSON" | jq -r 'if type == "array" then .[] | tostring else error("not an array") end' 2>/dev/null)" \
    || fail "SECTION_MANIFEST must be a JSON array of file names"

SECTIONS=()
INVALID=()
while IFS= read -r name; do
    [ -n "$name" ] || continue
    if [[ ! "$name" =~ ^section-[0-9][0-9]-[A-Za-z0-9._-]+\.md$ ]]; then
        INVALID+=("$name")
        continue
    fi
    duplicate="false"
    for seen in ${SECTIONS[@]+"${SECTIONS[@]}"}; do
        [ "$seen" = "$name" ] && duplicate="true"
    done
    [ "$duplicate" = "true" ] || SECTIONS+=("$name")
done <<<"$NAMES"

if [ "${#INVALID[@]}" -gt 0 ]; then
    fail "Invalid section name(s): $(printf '%s ' "${INVALID[@]}")(expected section-NN-name.md)"
fi
[ "${#SECTIONS[@]}" -gt 0 ] || fail "No sections found in manifest"

PROMPTS_DIR="$PLANNING_DIR/sections/.prompts"
mkdir -p "$PROMPTS_DIR"

for section in "${SECTIONS[@]}"; do
    cat >"$PROMPTS_DIR/$section.prompt" <<EOF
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

printf '%s\n' "${SECTIONS[@]}" | jq -R . | jq -s \
    --arg prompts_dir "$PROMPTS_DIR" \
    --argjson parallel "$PARALLEL" \
    --argjson swarm_size "$SWARM_SIZE" \
    '{success: true, section_count: length, sections: ., prompts_dir: $prompts_dir,
      parallel: $parallel, swarm_size: $swarm_size}'
