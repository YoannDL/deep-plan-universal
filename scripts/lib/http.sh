# shellcheck shell=bash
# HTTP helpers shared by validate-env.sh and review.sh.
#
# API keys never appear in a URL or on curl's command line (where `ps` and
# shell history could see them): the auth header is passed to curl as a
# config file on stdin.

# valid_secret VALUE -> success if VALUE only uses characters API keys use.
# This also guarantees the value cannot break out of the curl config line.
valid_secret() {
    [[ "$1" =~ ^[A-Za-z0-9._-]+$ ]]
}

# http_request URL HEADER_NAME VALUE_PREFIX SECRET OUT_FILE [BODY_FILE]
# Sends "HEADER_NAME: VALUE_PREFIX SECRET" (e.g. "Authorization: Bearer <key>";
# use an empty prefix for a bare key). GET, or POST with BODY_FILE as JSON.
# Writes the response body to OUT_FILE and prints the HTTP status code
# ("000" if the request failed or SECRET is malformed).
http_request() {
    local url="$1" header="$2" prefix="$3" secret="$4" out="$5" body="${6:-}"
    local -a args=(
        --silent --show-error
        --config -
        --connect-timeout "${DEEP_PLAN_CONNECT_TIMEOUT:-10}"
        --max-time "${DEEP_PLAN_HTTP_TIMEOUT:-300}"
        --output "$out"
        --write-out '%{http_code}'
    )
    if [ -n "$body" ]; then
        args+=(--header 'Content-Type: application/json' --data-binary "@$body")
    fi
    if ! valid_secret "$secret"; then
        echo "000"
        return 0
    fi
    printf 'header = "%s: %s%s"\n' "$header" "${prefix:+$prefix }" "$secret" \
        | curl "${args[@]}" "$url" 2>/dev/null || true
}

# api_error_message FILE -> the API's error message, if the body has one.
api_error_message() {
    jq -r '(.error.message? // .error? // empty) | tostring' "$1" 2>/dev/null | head -c 500 || true
}
