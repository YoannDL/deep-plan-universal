#!/usr/bin/env bash
# Create or resume a planning session next to the spec file.
# Prints a JSON result on stdout. Exits 1 on error.
#
# Usage: setup.sh --file <spec.md> [--review-mode external_llm|subagent|skip] [--force]
#   --force   start a new session even if one exists (keeps existing files)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

fail() {
    if command -v jq >/dev/null 2>&1; then
        jq -n --arg error "$1" '{success: false, error: $error}'
    else
        echo '{"success": false, "error": "jq not installed"}'
    fi
    exit 1
}

command -v jq >/dev/null 2>&1 || fail "jq not installed"

# abs_path FILE -> absolute, symlink-resolved directory + file name (no realpath needed).
abs_path() {
    local dir
    dir="$(cd "$(dirname "$1")" && pwd -P)" || return 1
    printf '%s/%s\n' "$dir" "$(basename "$1")"
}

SPEC_FILE=""
REVIEW_MODE="external_llm"
FORCE="false"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --file)
            [ "$#" -ge 2 ] || fail "--file needs a value"
            SPEC_FILE="$2"
            shift 2
            ;;
        --review-mode)
            [ "$#" -ge 2 ] || fail "--review-mode needs a value"
            REVIEW_MODE="$2"
            shift 2
            ;;
        --force)
            FORCE="true"
            shift
            ;;
        *)
            fail "Unknown option: $1"
            ;;
    esac
done

case "$REVIEW_MODE" in
    external_llm | subagent | skip) ;;
    *) fail "Invalid --review-mode: $REVIEW_MODE (expected external_llm, subagent or skip)" ;;
esac

[ -n "$SPEC_FILE" ] || fail "No spec file provided. Use --file <path>"
[ -f "$SPEC_FILE" ] || fail "Spec file not found: $SPEC_FILE"
[ -s "$SPEC_FILE" ] || fail "Spec file is empty"

SPEC_FILE="$(abs_path "$SPEC_FILE")"
PLANNING_DIR="$(dirname "$SPEC_FILE")"
CONFIG_FILE="$PLANNING_DIR/deep_plan_config.json"
mkdir -p "$PLANNING_DIR/sections"

MODE="new"
RESUME_FROM=1
NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
CREATED_AT="$NOW"

if [ -f "$CONFIG_FILE" ] && [ "$FORCE" != "true" ]; then
    MODE="resume"
    CREATED_AT="$(jq -r '.created_at // empty' "$CONFIG_FILE" 2>/dev/null || true)"
    [ -n "$CREATED_AT" ] || CREATED_AT="$NOW"

    # Resume after the last phase whose output exists.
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

CONFIG="$(jq -n \
    --arg plugin_root "$PLUGIN_ROOT" \
    --arg planning_dir "$PLANNING_DIR" \
    --arg initial_file "$SPEC_FILE" \
    --arg mode "$MODE" \
    --arg review_mode "$REVIEW_MODE" \
    --argjson resume_from_step "$RESUME_FROM" \
    --arg created_at "$CREATED_AT" \
    --arg updated_at "$NOW" \
    '{plugin_root: $plugin_root, planning_dir: $planning_dir, initial_file: $initial_file,
      mode: $mode, review_mode: $review_mode, resume_from_step: $resume_from_step,
      created_at: $created_at, updated_at: $updated_at}')"

printf '%s\n' "$CONFIG" >"$CONFIG_FILE.tmp" && mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"

printf '%s\n' "$CONFIG" | jq '{success: true, mode, planning_dir, initial_file, resume_from_step, review_mode}'
