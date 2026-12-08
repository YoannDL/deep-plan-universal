#!/usr/bin/env bats

load test_helper

setup() {
    common_setup
    GEN="$REPO/scripts/checks/generate-sections.sh"
    PLAN="$BATS_TEST_TMPDIR/plan"
    mkdir -p "$PLAN/sections"
}

manifest() {
    printf '<!-- SECTION_MANIFEST: %s -->\n\n# Section Index\n' "$1" >"$PLAN/sections/index.md"
}

@test "writes one prompt per section and reports them as JSON" {
    manifest '["section-01-setup.md", "section-02-core_api.md"]'
    run bash "$GEN" --planning-dir "$PLAN" --parallel --swarm-size 5
    [ "$status" -eq 0 ]
    [ "$(jq -r .section_count <<<"$output")" = "2" ]
    [ "$(jq -c .sections <<<"$output")" = '["section-01-setup.md","section-02-core_api.md"]' ]
    [ "$(jq -r .parallel <<<"$output")" = "true" ]
    [ "$(jq -r .swarm_size <<<"$output")" = "5" ]
    [ -f "$PLAN/sections/.prompts/section-01-setup.md.prompt" ]
    grep -q "Save it to: .*/sections/section-02-core_api.md" "$PLAN/sections/.prompts/section-02-core_api.md.prompt"
}

@test "rejects names that could escape the sections directory" {
    manifest '["section-01-ok.md", "section-02-../../../evil.md", "../section-03-x.md"]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"Invalid section name"* ]]
    [ ! -e "$PLAN/sections/.prompts" ]
    [ -z "$(find "$BATS_TEST_TMPDIR" -name 'evil.md*')" ]
}

@test "rejects names with a missing or wrong number prefix" {
    manifest '["section-1-setup.md"]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]

    manifest '["notes.md"]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]
}

@test "removes duplicate section names" {
    manifest '["section-01-a.md", "section-02-b.md", "section-01-a.md"]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 0 ]
    [ "$(jq -c .sections <<<"$output")" = '["section-01-a.md","section-02-b.md"]' ]
}

@test "fails clearly on a missing index, manifest or malformed manifest" {
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"index.md not found"* ]]

    printf '# Section Index\n' >"$PLAN/sections/index.md"
    run bash "$GEN" --planning-dir "$PLAN"
    [[ "$(jq -r .error <<<"$output")" == *"No SECTION_MANIFEST"* ]]

    manifest '["section-01-a.md",'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]
    [[ "$(jq -r .error <<<"$output")" == *"JSON array"* ]]

    manifest '[]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 1 ]
}

@test "validates arguments" {
    run bash "$GEN"
    [ "$status" -eq 1 ]
    run bash "$GEN" --planning-dir "$PLAN" --swarm-size 0
    [ "$status" -eq 1 ]
    run bash "$GEN" --planning-dir "$PLAN" --swarm-size abc
    [ "$status" -eq 1 ]
    run bash "$GEN" --planning-dir "$BATS_TEST_TMPDIR/missing"
    [ "$status" -eq 1 ]
    run bash "$GEN" --bogus
    [ "$status" -eq 1 ]
}

@test "produces valid JSON when the planning dir contains quotes" {
    PLAN="$BATS_TEST_TMPDIR/a \"quoted\" dir"
    mkdir -p "$PLAN/sections"
    manifest '["section-01-a.md"]'
    run bash "$GEN" --planning-dir "$PLAN"
    [ "$status" -eq 0 ]
    [ "$(jq -r .prompts_dir <<<"$output")" = "$(cd "$PLAN" && pwd -P)/sections/.prompts" ]
}
