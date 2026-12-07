#!/usr/bin/env bash
# Check the tools and API credentials deep-plan needs.
# Prints a JSON report on stdout. Exits 0 when valid, 1 otherwise.
#
# Usage: validate-env.sh
# Env:   GEMINI_API_KEY, OPENAI_API_KEY, MOONSHOT_API_KEY / KIMI_API_KEY,
#        DEEP_PLAN_TEST_KEYS=1 to check the API keys with a real (free) request.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
# shellcheck source=../lib/http.sh
. "$PLUGIN_ROOT/scripts/lib/http.sh"

# Without jq we cannot build JSON safely, so report that with a fixed string.
if ! command -v jq >/dev/null 2>&1; then
    echo '{"valid": false, "errors": ["jq not installed. Required for JSON parsing. Install: https://jqlang.org/download/"], "warnings": []}'
    exit 1
fi

errors=()
warnings=()
gemini_auth=""
openai_auth="false"
kimi_auth="false"

if ! command -v curl >/dev/null 2>&1; then
    errors+=("curl not installed. Required for API calls.")
fi
if ! command -v git >/dev/null 2>&1; then
    warnings+=("git not installed. Codebase research will be limited.")
fi

tmp_body="$(mktemp)"
trap 'rm -f "$tmp_body"' EXIT

# check_key NAME VALUE URL HEADER PREFIX -> 0 if usable
check_key() {
    local name="$1" value="$2" url="$3" header="$4" prefix="$5" status
    if ! valid_secret "$value"; then
        errors+=("$name contains unexpected characters (check for quotes, spaces or a trailing newline)")
        return 1
    fi
    if [ "${DEEP_PLAN_TEST_KEYS:-}" = "1" ]; then
        status="$(http_request "$url" "$header" "$prefix" "$value" "$tmp_body")"
        if [[ "$status" != 2* ]]; then
            errors+=("$name was rejected (HTTP $status)")
            return 1
        fi
    fi
    return 0
}

# Gemini: API key, or Vertex AI application default credentials.
if [ -n "${GEMINI_API_KEY:-}" ]; then
    if check_key GEMINI_API_KEY "$GEMINI_API_KEY" \
        "https://generativelanguage.googleapis.com/v1beta/models?pageSize=1" "x-goog-api-key" ""; then
        gemini_auth="api_key"
    else
        gemini_auth="invalid"
    fi
else
    adc_file="${GOOGLE_APPLICATION_CREDENTIALS:-${HOME}/.config/gcloud/application_default_credentials.json}"
    if [ -f "$adc_file" ]; then
        if [ -n "${GOOGLE_CLOUD_PROJECT:-}" ] && [ -n "${GOOGLE_CLOUD_LOCATION:-}" ]; then
            gemini_auth="vertex_ai_adc"
        else
            gemini_auth="adc_no_config"
            warnings+=("ADC found but GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_LOCATION not set")
        fi
    fi
fi

# OpenAI: the bearer token goes in the Authorization header value.
if [ -n "${OPENAI_API_KEY:-}" ]; then
    if check_key OPENAI_API_KEY "$OPENAI_API_KEY" \
        "https://api.openai.com/v1/models" "Authorization" "Bearer"; then
        openai_auth="true"
    fi
fi

if [ -n "${MOONSHOT_API_KEY:-}${KIMI_API_KEY:-}" ]; then
    kimi_auth="true"
fi

to_json_array() {
    if [ "$#" -eq 0 ]; then echo "[]"; else printf '%s\n' "$@" | jq -R . | jq -s .; fi
}

valid="true"
[ "${#errors[@]}" -eq 0 ] || valid="false"

jq -n \
    --argjson valid "$valid" \
    --argjson errors "$(to_json_array ${errors[@]+"${errors[@]}"})" \
    --argjson warnings "$(to_json_array ${warnings[@]+"${warnings[@]}"})" \
    --arg gemini_auth "$gemini_auth" \
    --argjson openai_auth "$openai_auth" \
    --argjson kimi_auth "$kimi_auth" \
    --arg plugin_root "$PLUGIN_ROOT" \
    '{valid: $valid, errors: $errors, warnings: $warnings,
      gemini_auth: (if $gemini_auth == "" then null else $gemini_auth end),
      openai_auth: $openai_auth, kimi_auth: $kimi_auth, plugin_root: $plugin_root}'

[ "$valid" = "true" ]
