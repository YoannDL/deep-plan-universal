#!/usr/bin/env bash
# External LLM review wrapper
# Usage: review.sh --plan <plan.md> --provider <gemini|openai> [--output <out.md>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Parse arguments
PLAN_FILE=""
PROVIDER=""
OUTPUT_FILE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --plan)
            PLAN_FILE="$2"
            shift 2
            ;;
        --provider)
            PROVIDER="$2"
            shift 2
            ;;
        --output)
            OUTPUT_FILE="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

if [ -z "$PLAN_FILE" ] || [ -z "$PROVIDER" ]; then
    echo "Usage: review.sh --plan <plan.md> --provider <gemini|openai> [--output <out.md>]"
    exit 1
fi

if [ ! -f "$PLAN_FILE" ]; then
    echo "Error: Plan file not found: $PLAN_FILE"
    exit 1
fi

# Read plan content
PLAN_CONTENT=$(cat "$PLAN_FILE")

# Build review prompt
REVIEW_PROMPT=$(cat << 'EOF'
You are a senior software architect reviewing an implementation plan.

Review the following plan and provide feedback on:
1. Architecture soundness and scalability
2. Missing edge cases or error handling
3. Security considerations
4. Performance implications
5. Testing coverage
6. Integration risks

Format your response as:
## Summary
Brief overall assessment

## Strengths
What's good about this plan

## Concerns
Potential issues or risks

## Suggestions
Specific improvements with rationale

## Questions
Anything that needs clarification

Here is the plan to review:
EOF
)

REVIEW_PROMPT="$REVIEW_PROMPT

$PLAN_CONTENT"

# Call appropriate API
case "$PROVIDER" in
    gemini)
        if [ -z "${GEMINI_API_KEY:-}" ]; then
            echo "Error: GEMINI_API_KEY not set"
            exit 1
        fi
        
        RESPONSE=$(curl -s "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-pro:generateContent?key=$GEMINI_API_KEY" \
            -H 'Content-Type: application/json' \
            -X POST \
            -d "{
                \"contents\": [{
                    \"parts\": [{\"text\": $(echo "$REVIEW_PROMPT" | jq -R -s .)}]
                }],
                \"generationConfig\": {
                    \"temperature\": 0.3,
                    \"maxOutputTokens\": 8192
                }
            }" 2>/dev/null)
        
        # Extract text from response
        REVIEW_TEXT=$(echo "$RESPONSE" | jq -r '.candidates[0].content.parts[0].text // "Error: No response generated"')
        ;;
        
    openai)
        if [ -z "${OPENAI_API_KEY:-}" ]; then
            echo "Error: OPENAI_API_KEY not set"
            exit 1
        fi
        
        RESPONSE=$(curl -s https://api.openai.com/v1/chat/completions \
            -H "Content-Type: application/json" \
            -H "Authorization: Bearer $OPENAI_API_KEY" \
            -d "{
                \"model\": \"gpt-4o\",
                \"messages\": [{\"role\": \"user\", \"content\": $(echo "$REVIEW_PROMPT" | jq -R -s .)}],
                \"temperature\": 0.3,
                \"max_tokens\": 8192
            }" 2>/dev/null)
        
        # Extract text from response
        REVIEW_TEXT=$(echo "$RESPONSE" | jq -r '.choices[0].message.content // "Error: No response generated"')
        ;;
        
    *)
        echo "Error: Unknown provider: $PROVIDER"
        exit 1
        ;;
esac

# Write output
if [ -n "$OUTPUT_FILE" ]; then
    echo "$REVIEW_TEXT" > "$OUTPUT_FILE"
    echo "Review written to: $OUTPUT_FILE"
else
    echo "$REVIEW_TEXT"
fi
