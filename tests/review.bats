#!/usr/bin/env bats

load test_helper

setup() {
    common_setup
    REVIEW="$REPO/scripts/llm_clients/review.sh"
    PLAN_FILE="$BATS_TEST_TMPDIR/claude-plan.md"
    printf '# Plan\nUse "quotes", back\\slashes and $dollars.\n' >"$PLAN_FILE"
}

@test "gemini: default model, key in header only, plan sent verbatim" {
    export GEMINI_API_KEY="AIzaSecret123"
    respond 200 '{"candidates": [{"content": {"parts": [{"text": "## Summary\nLooks good"}]}}]}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 0 ]
    [[ "$output" == *"Looks good"* ]]
    [ "$(cat "$STUB_LOG_DIR/curl.url")" = "https://generativelanguage.googleapis.com/v1beta/models/gemini-4-carbon:generateContent" ]
    grep -q '^header = "x-goog-api-key: AIzaSecret123"$' "$STUB_LOG_DIR/curl.config"
    refute_grep AIzaSecret123 "$STUB_LOG_DIR/curl.args"
    jq -e '.contents[0].parts[0].text | contains("Use \"quotes\", back\\slashes and $dollars.")' "$STUB_LOG_DIR/curl.body"
    jq -e '.generationConfig.maxOutputTokens == 16384' "$STUB_LOG_DIR/curl.body"
}

@test "gemini: model can be overridden" {
    export GEMINI_API_KEY="k" DEEP_PLAN_GEMINI_MODEL="gemini-3.8-flash"
    respond 200 '{"candidates": [{"content": {"parts": [{"text": "ok"}]}}]}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 0 ]
    [[ "$(cat "$STUB_LOG_DIR/curl.url")" == */models/gemini-3.8-flash:generateContent ]]
}

@test "openai: uses max_completion_tokens, model override and bearer header" {
    export OPENAI_API_KEY="sk-secret456" DEEP_PLAN_OPENAI_MODEL="gpt-5.5"
    respond 200 '{"choices": [{"message": {"content": "Solid plan"}}]}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider openai --output "$BATS_TEST_TMPDIR/reviews/openai.md"
    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/reviews/openai.md")" = "Solid plan" ]
    [ "$(cat "$STUB_LOG_DIR/curl.url")" = "https://api.openai.com/v1/chat/completions" ]
    grep -q '^header = "Authorization: Bearer sk-secret456"$' "$STUB_LOG_DIR/curl.config"
    refute_grep sk-secret456 "$STUB_LOG_DIR/curl.args"
    jq -e '.model == "gpt-5.5" and .max_completion_tokens == 16384 and (has("max_tokens") | not)' "$STUB_LOG_DIR/curl.body"
}

@test "openai: default model" {
    export OPENAI_API_KEY="sk-x"
    respond 200 '{"choices": [{"message": {"content": "ok"}}]}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider openai
    [ "$status" -eq 0 ]
    jq -e '.model == "gpt-6.2-sol"' "$STUB_LOG_DIR/curl.body"
}

@test "surfaces the API error message and HTTP status" {
    export OPENAI_API_KEY="sk-x"
    respond 400 '{"error": {"message": "The model does not exist", "type": "invalid_request_error"}}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider openai
    [ "$status" -eq 1 ]
    [[ "$output" == *"openai API returned HTTP 400: The model does not exist"* ]]
}

@test "reports network failures" {
    export GEMINI_API_KEY="k" STUB_CURL_FAIL=1
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 1 ]
    [[ "$output" == *"could not reach the gemini API"* ]]
}

@test "reports an empty or blocked response" {
    export GEMINI_API_KEY="k"
    respond 200 '{"promptFeedback": {"blockReason": "SAFETY"}}'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 1 ]
    [[ "$output" == *"no review text (reason: SAFETY)"* ]]
}

@test "validates inputs before calling the API" {
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 1 ]
    [[ "$output" == *"GEMINI_API_KEY not set"* ]]

    export GEMINI_API_KEY='bad key"'
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 1 ]
    [[ "$output" == *"unexpected characters"* ]]

    export GEMINI_API_KEY="k" DEEP_PLAN_GEMINI_MODEL="../../x"
    run bash "$REVIEW" --plan "$PLAN_FILE" --provider gemini
    [ "$status" -eq 1 ]
    [[ "$output" == *"Invalid model name"* ]]

    run bash "$REVIEW" --plan "$PLAN_FILE" --provider claude
    [ "$status" -eq 1 ]
    run bash "$REVIEW" --plan "$BATS_TEST_TMPDIR/missing.md" --provider openai
    [ "$status" -eq 1 ]
    run bash "$REVIEW" --plan
    [ "$status" -eq 1 ]
    [ ! -f "$STUB_LOG_DIR/curl.args" ]
}
