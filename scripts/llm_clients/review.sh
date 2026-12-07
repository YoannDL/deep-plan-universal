#!/usr/bin/env bash
# Ask an external LLM (Gemini or OpenAI) to review an implementation plan.
#
# Usage: review.sh --plan <plan.md> --provider <gemini|openai> [--output <out.md>]
# Env:   GEMINI_API_KEY / OPENAI_API_KEY (required for the chosen provider)
#        DEEP_PLAN_GEMINI_MODEL   (default: gemini-4-carbon)
#        DEEP_PLAN_OPENAI_MODEL   (default: gpt-6.2-sol)
#        DEEP_PLAN_MAX_OUTPUT_TOKENS (default: 16384)
#        DEEP_PLAN_HTTP_TIMEOUT   seconds for the whole request (default: 300)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
# shellcheck source=../lib/http.sh
. "$PLUGIN_ROOT/scripts/lib/http.sh"

die() {
    echo "Error: $*" >&2
    exit 1
}

usage="Usage: review.sh --plan <plan.md> --provider <gemini|openai> [--output <out.md>]"
PLAN_FILE=""
PROVIDER=""
OUTPUT_FILE=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --plan | --provider | --output)
            [ "$#" -ge 2 ] || die "$1 needs a value"
            case "$1" in
                --plan) PLAN_FILE="$2" ;;
                --provider) PROVIDER="$2" ;;
                --output) OUTPUT_FILE="$2" ;;
            esac
            shift 2
            ;;
        --help | -h)
            echo "$usage"
            exit 0
            ;;
        *)
            die "Unknown option: $1"
            ;;
    esac
done

if [ -z "$PLAN_FILE" ] || [ -z "$PROVIDER" ]; then
    die "$usage"
fi
[ -f "$PLAN_FILE" ] || die "Plan file not found: $PLAN_FILE"
command -v jq >/dev/null 2>&1 || die "jq not installed"
command -v curl >/dev/null 2>&1 || die "curl not installed"

MAX_TOKENS="${DEEP_PLAN_MAX_OUTPUT_TOKENS:-16384}"
[[ "$MAX_TOKENS" =~ ^[0-9]+$ ]] || die "DEEP_PLAN_MAX_OUTPUT_TOKENS must be a number"

REVIEW_PROMPT="You are a senior software architect reviewing an implementation plan.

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
"

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
request="$tmp_dir/request.json"
response="$tmp_dir/response.json"

case "$PROVIDER" in
    gemini)
        key="${GEMINI_API_KEY:-}"
        model="${DEEP_PLAN_GEMINI_MODEL:-gemini-4-carbon}"
        [ -n "$key" ] || die "GEMINI_API_KEY not set"
        jq -n --arg prompt "$REVIEW_PROMPT" --rawfile plan "$PLAN_FILE" --argjson max "$MAX_TOKENS" \
            '{contents: [{parts: [{text: ($prompt + "\n" + $plan)}]}],
              generationConfig: {maxOutputTokens: $max}}' >"$request"
        url="https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent"
        header="x-goog-api-key"
        prefix=""
        extract='[.candidates[0].content.parts[]?.text // empty] | join("")'
        ;;
    openai)
        key="${OPENAI_API_KEY:-}"
        model="${DEEP_PLAN_OPENAI_MODEL:-gpt-6.2-sol}"
        [ -n "$key" ] || die "OPENAI_API_KEY not set"
        jq -n --arg prompt "$REVIEW_PROMPT" --rawfile plan "$PLAN_FILE" \
            --arg model "$model" --argjson max "$MAX_TOKENS" \
            '{model: $model, messages: [{role: "user", content: ($prompt + "\n" + $plan)}],
              max_completion_tokens: $max}' >"$request"
        url="https://api.openai.com/v1/chat/completions"
        header="Authorization"
        prefix="Bearer"
        extract='.choices[0].message.content // empty'
        ;;
    *)
        die "Unknown provider: $PROVIDER (expected gemini or openai)"
        ;;
esac

[[ "$model" =~ ^[A-Za-z0-9._-]+$ ]] || die "Invalid model name: $model"
valid_secret "$key" || die "API key contains unexpected characters (check for quotes, spaces or a trailing newline)"

status="$(http_request "$url" "$header" "$prefix" "$key" "$response" "$request")"

if [ "$status" = "000" ] || [ -z "$status" ]; then
    die "could not reach the $PROVIDER API (network error or timeout)"
fi
if [[ "$status" != 2* ]]; then
    message="$(api_error_message "$response")"
    die "$PROVIDER API returned HTTP $status${message:+: $message}"
fi

REVIEW_TEXT="$(jq -r "$extract" "$response" 2>/dev/null || true)"
if [ -z "$REVIEW_TEXT" ]; then
    reason="$(jq -r '.promptFeedback.blockReason // .candidates[0].finishReason // .choices[0].finish_reason // empty' "$response" 2>/dev/null || true)"
    die "$PROVIDER returned no review text${reason:+ (reason: $reason)}"
fi

if [ -n "$OUTPUT_FILE" ]; then
    mkdir -p "$(dirname "$OUTPUT_FILE")"
    printf '%s\n' "$REVIEW_TEXT" >"$OUTPUT_FILE"
    echo "Review written to: $OUTPUT_FILE"
else
    printf '%s\n' "$REVIEW_TEXT"
fi
