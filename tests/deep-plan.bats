#!/usr/bin/env bats

load test_helper

setup() {
    common_setup
    DEEP_PLAN="$REPO/scripts/deep-plan.sh"
    SPEC="$(make_spec "$BATS_TEST_TMPDIR/planning")"
}

@test "--help prints usage" {
    run bash "$DEEP_PLAN" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage: deep-plan"* ]]
}

@test "fails without a spec file, with an unknown option or a bad review mode" {
    run bash "$DEEP_PLAN"
    [ "$status" -eq 1 ]
    [[ "$output" == *"No spec file provided"* ]]

    run bash "$DEEP_PLAN" "$SPEC" --nope
    [ "$status" -eq 1 ]
    [[ "$output" == *"Unknown option: --nope"* ]]

    run bash "$DEEP_PLAN" "$SPEC" --review-mode yolo
    [ "$status" -eq 1 ]
    [[ "$output" == *"invalid --review-mode"* ]]

    run bash "$DEEP_PLAN" "$SPEC" --review-mode
    [ "$status" -eq 1 ]
}

@test "prints validation errors instead of exiting silently" {
    export GEMINI_API_KEY='has spaces'
    run bash "$DEEP_PLAN" "$SPEC"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Environment validation failed"* ]]
    [[ "$output" == *"GEMINI_API_KEY contains unexpected characters"* ]]
}

@test "prints setup errors" {
    run bash "$DEEP_PLAN" "$BATS_TEST_TMPDIR/missing.md"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Setup failed: Spec file not found"* ]]
}

@test "unknown agent: prints the workflow prompt" {
    isolate_path
    run bash "$DEEP_PLAN" "$SPEC" --review-mode skip
    [ "$status" -eq 0 ]
    [[ "$output" == *"Detected Agent: unknown"* ]]
    [[ "$output" == *"Paste this prompt into your AI agent"* ]]
    [[ "$output" == *"SPEC FILE: "*"/planning/spec.md"* ]]
    [[ "$output" == *"REVIEW MODE: skip"* ]]
    [[ "$output" == *"Gemini: not configured"* ]]
    [[ "$output" == *"OpenAI: not configured"* ]]
}

@test "codex --auto runs codex exec with the prompt" {
    add_agent_stub codex
    export DEEP_PLAN_AGENT=codex
    run bash "$DEEP_PLAN" "$SPEC" --auto
    [ "$status" -eq 0 ]
    grep -q '^agent=codex$' "$STUB_LOG_DIR/agent.log"
    grep -q '^arg=exec$' "$STUB_LOG_DIR/agent.log"
    grep -q 'deep-plan implementation planning workflow' "$STUB_LOG_DIR/agent.log"
}

@test "kimi --auto runs kimi -p, not kimi exec" {
    add_agent_stub kimi
    export DEEP_PLAN_AGENT=kimi
    run bash "$DEEP_PLAN" "$SPEC" --auto
    [ "$status" -eq 0 ]
    grep -q '^agent=kimi$' "$STUB_LOG_DIR/agent.log"
    grep -q '^arg=-p$' "$STUB_LOG_DIR/agent.log"
    refute_grep '^arg=exec$' "$STUB_LOG_DIR/agent.log"
}

@test "claude --auto runs claude -p" {
    add_agent_stub claude
    export DEEP_PLAN_AGENT=claude
    run bash "$DEEP_PLAN" "$SPEC" --auto
    [ "$status" -eq 0 ]
    grep -q '^arg=-p$' "$STUB_LOG_DIR/agent.log"
}

@test "interactive mode prints the prompt and does not launch the agent" {
    add_agent_stub codex
    export DEEP_PLAN_AGENT=codex
    run bash "$DEEP_PLAN" "$SPEC"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Start 'codex' and paste this prompt"* ]]
    [ ! -f "$STUB_LOG_DIR/agent.log" ]
}

@test "detection: running inside Claude Code beats an installed codex" {
    isolate_path
    add_agent_stub codex
    export CLAUDECODE=1
    run bash "$DEEP_PLAN" "$SPEC"
    [[ "$output" == *"Detected Agent: claude"* ]]
}

@test "detection: installed CLIs are tried in the order codex, kimi, claude" {
    isolate_path
    add_agent_stub kimi claude
    run bash "$DEEP_PLAN" "$SPEC"
    [[ "$output" == *"Detected Agent: kimi"* ]]

    add_agent_stub codex
    run bash "$DEEP_PLAN" "$SPEC"
    [[ "$output" == *"Detected Agent: codex"* ]]
}

@test "detection: codex needs no config file to be detected" {
    isolate_path
    add_agent_stub codex
    run bash "$DEEP_PLAN" "$SPEC"
    [[ "$output" == *"Detected Agent: codex"* ]]
}
