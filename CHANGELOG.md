# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Fixed

- `deep-plan.sh`: agent detection had a broken test expression and wrong
  `&&`/`||` precedence. Detection is now explicit: `DEEP_PLAN_AGENT`, then the
  agent the script runs inside, then installed CLIs (codex, kimi, claude).
- `deep-plan.sh`: a failed environment check stopped the script under `set -e`
  before the errors were printed. The exit status is now captured and errors shown.
- `deep-plan.sh` printed `Gemini: null` / `OpenAI: false` when no key was set; it
  now prints `not configured`.
- Kimi Code non-interactive mode uses `kimi -p`, not the non-existent `kimi exec`.
- JSON output from `setup.sh`, `validate-env.sh` and `generate-sections.sh` is built
  with `jq`, so paths containing quotes or backslashes no longer produce invalid JSON.
- `generate-sections.sh` only accepts manifest names matching
  `section-NN-[A-Za-z0-9._-]+.md` and removes duplicates, so a manifest cannot write
  files outside `sections/.prompts/`.
- `setup.sh` no longer needs `realpath` (missing on older macOS), honours `--force`,
  validates `--review-mode`, and keeps `created_at` when resuming.

### Security

- API keys are no longer passed in the URL (`?key=`) or on curl's command line,
  where they were visible in the process list and logs. They are sent in the
  `x-goog-api-key` / `Authorization` headers through a curl config read from stdin,
  and keys with unexpected characters are rejected.

### Changed

- `review.sh`: the retired `gemini-1.5-pro` default is replaced with
  `gemini-4-carbon` (override with `DEEP_PLAN_GEMINI_MODEL`); OpenAI uses
  `max_completion_tokens` instead of the deprecated `max_tokens`, with `gpt-6.2-sol`
  as the default model (override with `DEEP_PLAN_OPENAI_MODEL`). HTTP errors and API
  error messages are reported, and requests have timeouts.
- `validate-env.sh` checks keys (with `DEEP_PLAN_TEST_KEYS=1`) against the model
  list endpoints instead of a paid generation call.
- `deep-plan.sh --auto` runs `claude -p` when Claude Code is detected.

### Added

- bats-core test suite for every script (no network: `curl` and the agent CLIs are
  stubbed), shellcheck configuration, and GitHub Actions CI on Ubuntu and macOS.
- `examples/password-reset/` with a sample spec and section index.
- LICENSE (MIT, original copyright retained) and this changelog.
