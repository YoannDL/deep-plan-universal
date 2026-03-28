#!/usr/bin/env bash
# Main entry point for deep-plan (universal)
# Works with: Codex CLI, Kimi Code, or standalone

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"

# Detect which agent we're running under
AGENT="unknown"
if [ -n "${CLAUDE_CODE:-}" ] || [ -n "${CLAUDE_CODE_DEBUG:-}" ]; then
    AGENT="claude"
elif [ -n "${CODEX_SESSION:-}" ] || command -v codex &>/dev/null && [ -f "$HOME/.codex/config.toml" 2>/dev/null ]; then
    AGENT="codex"
elif command -v kimi &>/dev/null; then
    AGENT="kimi"
fi

# Parse arguments
SPEC_FILE=""
INTERACTIVE="true"
RESEARCH="ask"
REVIEW_MODE="external_llm"

show_help() {
    cat << 'EOF'
Deep-Plan Universal - Implementation planning for AI coding agents

Usage: deep-plan <spec-file.md> [options]

Options:
    --auto              Non-interactive mode (auto-approve)
    --research          Enable research phase
    --no-research       Skip research phase
    --review-mode       external_llm|subagent|skip (default: external_llm)
    --help              Show this help

Examples:
    deep-plan planning/auth-spec.md
    deep-plan planning/api-spec.md --research --auto
    deep-plan planning/feature.md --review-mode skip

Environment:
    GEMINI_API_KEY      For Gemini external review
    OPENAI_API_KEY      For OpenAI external review
    DEEP_PLAN_DEBUG     Set to 1 for verbose output
EOF
}

# Parse args
while [[ $# -gt 0 ]]; do
    case $1 in
        --help|-h)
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
            REVIEW_MODE="$2"
            shift 2
            ;;
        -*)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
        *)
            if [ -z "$SPEC_FILE" ]; then
                SPEC_FILE="$1"
            fi
            shift
            ;;
    esac
done

if [ -z "$SPEC_FILE" ]; then
    echo "Error: No spec file provided"
    show_help
    exit 1
fi

# Convert to absolute path
if [[ ! "$SPEC_FILE" = /* ]]; then
    SPEC_FILE="$(pwd)/$SPEC_FILE"
fi

echo "═══════════════════════════════════════════════════════════════"
echo "  Deep-Plan Universal"
echo "  Detected Agent: $AGENT"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# Step 1: Validate environment
echo "🔍 Validating environment..."
VALIDATION=$(bash "$PLUGIN_ROOT/scripts/checks/validate-env.sh" 2>&1)
VALID=$(echo "$VALIDATION" | jq -r '.valid')

if [ "$VALID" != "true" ]; then
    echo "❌ Environment validation failed:"
    echo "$VALIDATION" | jq -r '.errors[]' 2>/dev/null || echo "$VALIDATION"
    exit 1
fi

GEMINI_AUTH=$(echo "$VALIDATION" | jq -r '.gemini_auth')
OPENAI_AUTH=$(echo "$VALIDATION" | jq -r '.openai_auth')

echo "✅ Environment validated"
echo "   Gemini: $GEMINI_AUTH"
echo "   OpenAI: $OPENAI_AUTH"
echo ""

# Step 2: Setup planning session
echo "📋 Setting up planning session..."
SETUP=$(bash "$PLUGIN_ROOT/scripts/checks/setup.sh" --file "$SPEC_FILE" --review-mode "$REVIEW_MODE")

if [ "$(echo "$SETUP" | jq -r '.success')" != "true" ]; then
    echo "❌ Setup failed:"
    echo "$SETUP" | jq -r '.error'
    exit 1
fi

MODE=$(echo "$SETUP" | jq -r '.mode')
PLANNING_DIR=$(echo "$SETUP" | jq -r '.planning_dir')
RESUME_FROM=$(echo "$SETUP" | jq -r '.resume_from_step')

echo "   Mode: $MODE"
echo "   Planning directory: $PLANNING_DIR"
if [ "$MODE" = "resume" ]; then
    echo "   Resuming from step: $RESUME_FROM"
fi
echo ""

# Step 3: Generate agent-specific prompt
echo "🚀 Preparing workflow..."

# Create the workflow prompt based on agent
WORKFLOW_PROMPT=$(cat << EOF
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
- Run external LLM review using scripts/llm_clients/review.sh
- Integrate feedback into claude-integration-notes.md

Phase 6: TDD Plan
- Create claude-plan-tdd.md with test stubs

Phase 7: Section Splitting
- Read $PLUGIN_ROOT/references/section-index.md FIRST
- Create sections/index.md with SECTION_MANIFEST
- Generate section files

Start by reading the spec file and asking about research preferences.
EOF
)

# Step 4: Execute with appropriate agent
case "$AGENT" in
    claude)
        # For Claude Code, output instructions for the user to paste
        echo "═══════════════════════════════════════════════════════════════"
        echo "  Copy and paste the following to Claude Code:"
        echo "═══════════════════════════════════════════════════════════════"
        echo ""
        echo "/deep-plan @${SPEC_FILE#$PLANNING_DIR/}"
        echo ""
        echo "Or if the plugin isn't installed, paste this prompt:"
        echo ""
        echo "$WORKFLOW_PROMPT"
        ;;
        
    codex)
        if [ "$INTERACTIVE" = "true" ]; then
            echo "Starting interactive Codex session..."
            echo "Paste the following prompt:"
            echo ""
            echo "$WORKFLOW_PROMPT"
        else
            echo "Running in non-interactive mode with codex exec..."
            codex exec "$WORKFLOW_PROMPT"
        fi
        ;;
        
    kimi)
        if [ "$INTERACTIVE" = "true" ]; then
            echo "Starting Kimi Code session..."
            kimi "$WORKFLOW_PROMPT"
        else
            echo "Running in non-interactive mode..."
            kimi exec "$WORKFLOW_PROMPT"
        fi
        ;;
        
    *)
        echo "═══════════════════════════════════════════════════════════════"
        echo "  Agent detection failed or unsupported agent"
        echo "═══════════════════════════════════════════════════════════════"
        echo ""
        echo "Copy and paste this workflow prompt to your AI agent:"
        echo ""
        echo "$WORKFLOW_PROMPT"
        ;;
esac

echo ""
echo "✅ Deep-plan initiated successfully"
