# shellcheck shell=bash
# Shared setup for the bats suites. Every test gets its own temp dir, a fake
# curl on PATH, and a clean environment (no real API keys or agent markers).

common_setup() {
    REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
    export STUB_LOG_DIR="$BATS_TEST_TMPDIR/log"
    STUB_BIN="$BATS_TEST_TMPDIR/bin"
    mkdir -p "$STUB_LOG_DIR" "$STUB_BIN" "$BATS_TEST_TMPDIR/home"
    cp "$REPO/tests/stubs/curl" "$STUB_BIN/curl"
    export PATH="$STUB_BIN:$PATH"
    export HOME="$BATS_TEST_TMPDIR/home"
    unset GEMINI_API_KEY OPENAI_API_KEY MOONSHOT_API_KEY KIMI_API_KEY \
        GOOGLE_APPLICATION_CREDENTIALS GOOGLE_CLOUD_PROJECT GOOGLE_CLOUD_LOCATION \
        DEEP_PLAN_TEST_KEYS DEEP_PLAN_AGENT CLAUDECODE CODEX_SANDBOX CODEX_SESSION \
        DEEP_PLAN_GEMINI_MODEL DEEP_PLAN_OPENAI_MODEL STUB_CURL_STATUS STUB_CURL_RESPONSE STUB_CURL_FAIL
}

# add_agent_stub NAME... : put fake agent CLIs on PATH.
add_agent_stub() {
    local name
    for name in "$@"; do
        cp "$REPO/tests/stubs/agent" "$STUB_BIN/$name"
    done
}

# isolate_path : keep only the stubs plus the directories holding the tools the
# scripts need, so real codex/kimi/claude installs cannot affect detection.
isolate_path() {
    local jq_dir bash_dir
    jq_dir="$(dirname "$(command -v jq)")"
    bash_dir="$(dirname "$(command -v bash)")"
    export PATH="$STUB_BIN:$jq_dir:$bash_dir:/usr/bin:/bin"
}

# make_spec DIR [NAME] : write a small spec file and print its path.
make_spec() {
    local dir="$1" name="${2:-spec.md}"
    mkdir -p "$dir"
    printf '# Feature\nBuild a login page.\n' >"$dir/$name"
    printf '%s\n' "$dir/$name"
}

# respond STATUS JSON : make the fake curl answer with this status and body.
respond() {
    export STUB_CURL_STATUS="$1"
    export STUB_CURL_RESPONSE="$BATS_TEST_TMPDIR/response.json"
    printf '%s' "$2" >"$STUB_CURL_RESPONSE"
}

# refute_grep PATTERN FILE : fail if FILE contains PATTERN.
# (A bare `! grep` does not fail a bats test.)
refute_grep() {
    if grep -q -- "$1" "$2"; then
        echo "unexpected match for '$1' in $2" >&2
        return 1
    fi
}
