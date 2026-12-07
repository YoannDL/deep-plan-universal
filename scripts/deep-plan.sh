#!/usr/bin/env bash
# Main entry point for deep-plan (universal).
# Works with: Claude Code, Codex CLI, Kimi Code, or any agent you paste a prompt into.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"

# detect_agent -> claude | codex | kimi | unknown
# 1. DEEP_PLAN_AGENT, if set, always wins.
# 2. Otherwise, the agent whose shell we are running inside (env markers).
# 3. Otherwise, the first installed CLI, in the order codex, kimi, claude.
detect_agent() {
    if [ -n "${DEEP_PLAN_AGENT:-}" ]; then
        echo "$DEEP_PLAN_AGENT"
    elif [ -n "${CLAUDECODE:-}" ]; then
        echo "claude"
    elif [ -n "${CODEX_SANDBOX:-}" ] || [ -n "${CODEX_SESSION:-}" ]; then
        echo "codex"
    elif command -v codex >/dev/null 2>&1; then
        echo "codex"
    elif command -v kimi >/dev/null 2>&1; then
        echo "kimi"
    elif command -v claude >/dev/null 2>&1; then
        echo "claude"
    else
        echo "unknown"
    fi
}

show_help() {
    cat <<'EOF'
Deep-Plan Universal - Implementation planning for AI coding agents

Usage: deep-plan <spec-file.md> [options]

Options:
    --auto              Non-interactive mode: run the agent's headless command
    --research          Enable research phase
    --no-research       Skip research phase
    --review-mode MODE  external_llm|subagent|skip (default: external_llm)
    --help              Show this help

Examples:
    deep-plan planning/auth-spec.md
    deep-plan planning/api-spec.md --research --auto
    deep-plan planning/feature.md --review-mode skip

Environment:
    DEEP_PLAN_AGENT         Force the agent: claude, codex, kimi or unknown
    GEMINI_API_KEY          For Gemini external review
    OPENAI_API_KEY          For OpenAI external review
    DEEP_PLAN_GEMINI_MODEL  Gemini model for review (default: gemini-4-carbon)
    DEEP_PLAN_OPENAI_MODEL  OpenAI model for review (default: gpt-6.2-sol)
    DEEP_PLAN_TEST_KEYS     Set to 1 to check API keys on startup
EOF
}

SPEC_FILE=""
INTERACTIVE="true"
RESEARCH="ask"
REVIEW_MODE="external_llm"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --help | -h)
            show_help
            exit 0
            ;;
        --auto)
            INTERACTIVE="false"
            shift
            ;;
        --research)
            RESEARCH="yes"
            shift
            ;;
        --no-research)
            RESEARCH="no"
            shift
            ;;
        --review-mode)
            if [ "$#" -lt 2 ]; then
                echo "Error: --review-mode needs a value" >&2
                exit 1
            fi
            REVIEW_MODE="$2"
            shift 2
            ;;
        -*)
            echo "Unknown option: $1" >&2
            show_help >&2
            exit 1
            ;;
        *)
            if [ -n "$SPEC_FILE" ]; then
                echo "Error: only one spec file is supported (got '$SPEC_FILE' and '$1')" >&2
                exit 1
            fi
            SPEC_FILE="$1"
            shift
            ;;
    esac
done

case "$REVIEW_MODE" in
    external_llm | subagent | skip) ;;
    *)
        echo "Error: invalid --review-mode '$REVIEW_MODE' (expected external_llm, subagent or skip)" >&2
        exit 1
        ;;
esac

if [ -z "$SPEC_FILE" ]; then
    echo "Error: No spec file provided" >&2
    show_help >&2
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "Error: jq is required. Install it: https://jqlang.org/download/" >&2
    exit 1
fi

AGENT="$(detect_agent)"

echo "═══════════════════════════════════════════════════════════════"
echo "  Deep-Plan Universal"
echo "  Detected Agent: $AGENT"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# Step 1: validate the environment. validate-env.sh exits 1 when invalid, so
# capture its status instead of letting `set -e` stop us before we report why.
echo "🔍 Validating environment..."
validation_status=0
VALIDATION="$(bash "$PLUGIN_ROOT/scripts/checks/validate-env.sh")" || validation_status=$?

if [ "$validation_status" -ne 0 ] || [ "$(jq -r '.valid' <<<"$VALIDATION" 2>/dev/null)" != "true" ]; then
    echo "❌ Environment validation failed:"
    jq -r '.errors[]' <<<"$VALIDATION" 2>/dev/null | sed 's/^/   - /' || echo "$VALIDATION"
    exit 1
fi

jq -r '.warnings[]' <<<"$VALIDATION" | sed 's/^/   ⚠ /'
echo "✅ Environment validated"
echo "   Gemini: $(jq -r '.gemini_auth // "not configured"' <<<"$VALIDATION")"
echo "   OpenAI: $(jq -r 'if .openai_auth then "api_key" else "not configured" end' <<<"$VALIDATION")"
echo ""

# Step 2: create or resume the planning session.
echo "📋 Setting up planning session..."
setup_status=0
SETUP="$(bash "$PLUGIN_ROOT/scripts/checks/setup.sh" --file "$SPEC_FILE" --review-mode "$REVIEW_MODE")" \
    || setup_status=$?

if [ "$setup_status" -ne 0 ] || [ "$(jq -r '.success' <<<"$SETUP" 2>/dev/null)" != "true" ]; then
    echo "❌ Setup failed: $(jq -r '.error // "unknown error"' <<<"$SETUP" 2>/dev/null || echo "$SETUP")"
    exit 1
fi

MODE="$(jq -r '.mode' <<<"$SETUP")"
PLANNING_DIR="$(jq -r '.planning_dir' <<<"$SETUP")"
SPEC_FILE="$(jq -r '.initial_file' <<<"$SETUP")"
RESUME_FROM="$(jq -r '.resume_from_step' <<<"$SETUP")"

echo "   Mode: $MODE"
echo "   Planning directory: $PLANNING_DIR"
if [ "$MODE" = "resume" ]; then
    echo "   Resuming from step: $RESUME_FROM"
fi
echo ""

# Step 3: build the workflow prompt.
echo "🚀 Preparing workflow..."
WORKFLOW_PROMPT="$(
    cat <<EOF
You are executing the deep-plan implementation planning workflow.

DETECTED AGENT: $AGENT
MODE: $MODE
PLANNING DIRECTORY: $PLANNING_DIR
SPEC FILE: $SPEC_FILE
RESEARCH: $RESEARCH
REVIEW MODE: $REVIEW_MODE

WORKFLOW PHASES:

Phase 1: Research (if enabled)
- Ask user about codebase research needs
- Ask user about web research needs
- Write findings to claude-research.md

Phase 2: Interview
- Ask 5-10 structured questions about requirements
- Cover: functionality, edge cases, integrations, testing
- Write Q&A to claude-interview.md

Phase 3: Spec Synthesis
- Combine spec + research + interview
- Write claude-spec.md

Phase 4: Plan Generation
- Read $PLUGIN_ROOT/references/plan-writing.md FIRST
- Create detailed implementation plan in claude-plan.md
- MUST be prose only, ZERO code implementations

Phase 5: External Review (if keys available)
- Run external LLM review using $PLUGIN_ROOT/scripts/llm_clients/review.sh
- Integrate feedback into claude-integration-notes.md

Phase 6: TDD Plan
- Create claude-plan-tdd.md with test stubs

Phase 7: Section Splitting
- Read $PLUGIN_ROOT/references/section-index.md FIRST
- Create sections/index.md with SECTION_MANIFEST
- Generate section files

Start by reading the spec file and asking about research preferences.
EOF
)"

print_prompt() {
    echo "═══════════════════════════════════════════════════════════════"
    echo "  $1"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    echo "$WORKFLOW_PROMPT"
}

# Step 4: hand the prompt to the agent.
case "$AGENT" in
    claude)
        if [ "$INTERACTIVE" = "true" ]; then
            print_prompt "Paste this prompt into Claude Code:"
        else
            echo "Running non-interactively with: claude -p"
            claude -p "$WORKFLOW_PROMPT"
        fi
        ;;
    codex)
        if [ "$INTERACTIVE" = "true" ]; then
            print_prompt "Start 'codex' and paste this prompt:"
        else
            echo "Running non-interactively with: codex exec"
            codex exec "$WORKFLOW_PROMPT"
        fi
        ;;
    kimi)
        if [ "$INTERACTIVE" = "true" ]; then
            print_prompt "Start 'kimi' and paste this prompt:"
        else
            echo "Running non-interactively with: kimi -p"
            kimi -p "$WORKFLOW_PROMPT"
        fi
        ;;
    *)
        print_prompt "No supported agent detected. Paste this prompt into your AI agent:"
        ;;
esac

echo ""
echo "✅ Deep-plan initiated successfully"
