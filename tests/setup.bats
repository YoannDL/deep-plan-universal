#!/usr/bin/env bats

load test_helper

setup() {
    common_setup
    SETUP="$REPO/scripts/checks/setup.sh"
}

@test "fails with JSON when no spec file is given" {
    run bash "$SETUP"
    [ "$status" -eq 1 ]
    [ "$(jq -r .success <<<"$output")" = "false" ]
    [[ "$(jq -r .error <<<"$output")" == *"No spec file"* ]]
}

@test "fails when the spec file is missing or empty" {
    run bash "$SETUP" --file "$BATS_TEST_TMPDIR/nope.md"
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"not found"* ]]

    : >"$BATS_TEST_TMPDIR/empty.md"
    run bash "$SETUP" --file "$BATS_TEST_TMPDIR/empty.md"
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"empty"* ]]
}

@test "rejects an invalid review mode and a missing option value" {
    spec="$(make_spec "$BATS_TEST_TMPDIR/p")"
    run bash "$SETUP" --file "$spec" --review-mode yolo
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"Invalid --review-mode"* ]]

    run bash "$SETUP" --file
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"needs a value"* ]]
}

@test "creates a new session with an absolute path from a relative spec path" {
    make_spec "$BATS_TEST_TMPDIR/plan" >/dev/null
    cd "$BATS_TEST_TMPDIR"
    run bash "$SETUP" --file plan/spec.md --review-mode skip
    [ "$status" -eq 0 ]
    [ "$(jq -r .success <<<"$output")" = "true" ]
    [ "$(jq -r .mode <<<"$output")" = "new" ]
    [ "$(jq -r .resume_from_step <<<"$output")" = "1" ]
    [ "$(jq -r .review_mode <<<"$output")" = "skip" ]
    initial="$(jq -r .initial_file <<<"$output")"
    [[ "$initial" == /* ]]
    [[ "$initial" == */plan/spec.md ]]
    [ -d "$BATS_TEST_TMPDIR/plan/sections" ]
    jq -e '.created_at and .updated_at' "$BATS_TEST_TMPDIR/plan/deep_plan_config.json"
}

@test "produces valid JSON for paths containing quotes, spaces and backslashes" {
    dir="$BATS_TEST_TMPDIR/my \"odd\" dir\\x"
    spec="$(make_spec "$dir")"
    run bash "$SETUP" --file "$spec"
    [ "$status" -eq 0 ]
    [ "$(jq -r .planning_dir <<<"$output")" = "$(cd "$dir" && pwd -P)" ]
    jq -e . "$dir/deep_plan_config.json" >/dev/null
}

@test "resumes after the last completed phase and keeps created_at" {
    spec="$(make_spec "$BATS_TEST_TMPDIR/plan")"
    bash "$SETUP" --file "$spec" >/dev/null
    jq '.created_at = "2020-01-01T00:00:00Z"' "$BATS_TEST_TMPDIR/plan/deep_plan_config.json" >"$BATS_TEST_TMPDIR/c.json"
    mv "$BATS_TEST_TMPDIR/c.json" "$BATS_TEST_TMPDIR/plan/deep_plan_config.json"
    touch "$BATS_TEST_TMPDIR/plan/claude-plan.md"

    run bash "$SETUP" --file "$spec"
    [ "$status" -eq 0 ]
    [ "$(jq -r .mode <<<"$output")" = "resume" ]
    [ "$(jq -r .resume_from_step <<<"$output")" = "6" ]
    [ "$(jq -r .created_at "$BATS_TEST_TMPDIR/plan/deep_plan_config.json")" = "2020-01-01T00:00:00Z" ]
}

@test "--force starts a new session even when one exists" {
    spec="$(make_spec "$BATS_TEST_TMPDIR/plan")"
    bash "$SETUP" --file "$spec" >/dev/null
    touch "$BATS_TEST_TMPDIR/plan/claude-plan.md"

    run bash "$SETUP" --file "$spec" --force
    [ "$status" -eq 0 ]
    [ "$(jq -r .mode <<<"$output")" = "new" ]
    [ "$(jq -r .resume_from_step <<<"$output")" = "1" ]
    [ -f "$BATS_TEST_TMPDIR/plan/claude-plan.md" ]
}

@test "does not need realpath" {
    spec="$(make_spec "$BATS_TEST_TMPDIR/plan")"
    printf '#!/bin/sh\necho "realpath must not be called" >&2\nexit 99\n' >"$STUB_BIN/realpath"
    chmod +x "$STUB_BIN/realpath"
    run bash "$SETUP" --file "$spec"
    [ "$status" -eq 0 ]
}
