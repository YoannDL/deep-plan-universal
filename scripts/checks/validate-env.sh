#!/usr/bin/env bash
# Universal environment validator for deep-plan
# Works with: Claude Code, Codex CLI, Kimi Code

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

errors=()
warnings=()
gemini_auth="null"
openai_auth="false"

# Check required tools
if ! command -v jq &> /dev/null; then
    errors+=("jq not installed. Required for JSON parsing. Install: https://jqlang.github.io/jq/")
fi

if ! command -v curl &> /dev/null; then
    errors+=("curl not installed. Required for API calls.")
fi

# Check for optional but recommended tools
if ! command -v git &> /dev/null; then
    warnings+=("git not installed. Codebase research will be limited.")
fi

# Check Gemini auth
if [ -n "${GEMINI_API_KEY:-}" ]; then
    gemini_auth='"api_key"'
    
    # Test the key with a minimal API call
    if [ "${DEEP_PLAN_TEST_KEYS:-}" = "1" ]; then
        TEST_RESPONSE=$(curl -s "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$GEMINI_API_KEY" \
            -H 'Content-Type: application/json' \
            -X POST \
            -d '{"contents": [{"parts": [{"text": "Hi"}]}]}' 2>/dev/null || echo '{"error": "curl failed"}')
        
        if echo "$TEST_RESPONSE" | grep -q '"error"'; then
            errors+=("GEMINI_API_KEY appears invalid or rate-limited")
            gemini_auth='"invalid"'
        fi
    fi
else
    # Check for Google Cloud ADC
    ADC_PATH="${HOME}/.config/gcloud/application_default_credentials.json"
    if [ -n "${GOOGLE_APPLICATION_CREDENTIALS:-}" ] && [ -f "${GOOGLE_APPLICATION_CREDENTIALS}" ]; then
        if [ -n "${GOOGLE_CLOUD_PROJECT:-}" ] && [ -n "${GOOGLE_CLOUD_LOCATION:-}" ]; then
            gemini_auth='"vertex_ai_adc"'
        else
            gemini_auth='"adc_no_config"'
            warnings+=("ADC found but GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_LOCATION not set")
        fi
    elif [ -f "$ADC_PATH" ]; then
        if [ -n "${GOOGLE_CLOUD_PROJECT:-}" ] && [ -n "${GOOGLE_CLOUD_LOCATION:-}" ]; then
            gemini_auth='"vertex_ai_adc"'
        else
            gemini_auth='"adc_no_config"'
            warnings+=("ADC found but GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_LOCATION not set")
        fi
    fi
fi

# Check OpenAI auth
if [ -n "${OPENAI_API_KEY:-}" ]; then
    openai_auth="true"
    
    # Test the key with a minimal API call
    if [ "${DEEP_PLAN_TEST_KEYS:-}" = "1" ]; then
        TEST_RESPONSE=$(curl -s https://api.openai.com/v1/models \
            -H "Authorization: Bearer $OPENAI_API_KEY" 2>/dev/null || echo '{"error": "curl failed"}')
        
        if echo "$TEST_RESPONSE" | grep -q '"error"'; then
            errors+=("OPENAI_API_KEY appears invalid")
            openai_auth="false"
        fi
    fi
fi

# Check Kimi API (for Kimi Code users)
kimi_auth="false"
if [ -n "${MOONSHOT_API_KEY:-}" ] || [ -n "${KIMI_API_KEY:-}" ]; then
    kimi_auth="true"
fi

# Build JSON output
errors_json="[]"
if [ ${#errors[@]} -gt 0 ]; then
    errors_json=$(printf '%s\n' "${errors[@]}" | jq -R . | jq -s .)
fi

warnings_json="[]"
if [ ${#warnings[@]} -gt 0 ]; then
    warnings_json=$(printf '%s\n' "${warnings[@]}" | jq -R . | jq -s .)
fi

valid=$([ ${#errors[@]} -eq 0 ] && echo "true" || echo "false")

# Output JSON
cat << EOF
{
    "valid": $valid,
    "errors": $errors_json,
    "warnings": $warnings_json,
    "gemini_auth": $gemini_auth,
    "openai_auth": $openai_auth,
    "kimi_auth": $kimi_auth,
    "plugin_root": "$PLUGIN_ROOT"
}
EOF

exit $([ "$valid" = "true" ] && echo 0 || echo 1)
