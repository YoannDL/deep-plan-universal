# Deep-Plan Universal

[![CI](https://github.com/YoannDL/deep-plan-universal/actions/workflows/ci.yml/badge.svg)](https://github.com/YoannDL/deep-plan-universal/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A planning workflow for AI coding agents (Claude Code, OpenAI Codex CLI, Kimi Code)
written as plain shell scripts, so it runs in any of them.

## What problem this solves

Ask a coding agent to "add password reset" and it starts writing code right away.
It guesses at requirements and misses edge cases, and you end up with one big change
that is hard to review. Deep-Plan puts a structured planning pass in front of the code:

1. **Interview**: the agent asks you 5-10 targeted questions instead of guessing.
2. **Spec and plan**: it writes a prose implementation plan with no code yet, so it is cheap to change.
3. **External review** (optional): a second model (Gemini or OpenAI) critiques the plan.
4. **TDD plan**: tests are listed before implementation.
5. **Sections**: the plan is split into small, self-contained units that you (or
   parallel agents) can implement and review one at a time.

Everything is written as Markdown files next to your spec, so the plan can be
reviewed in a pull request like any other change.

This project is a shell-script port of Pierce Lamb's
[deep-plan](https://github.com/piercelamb/deep-plan) Claude Code plugin, adapted so
the same workflow works with other agents. See [Credits](#credits).

## Requirements

- bash 3.2+ (the default bash on macOS works), `jq`, `curl`
- One of: [Claude Code](https://docs.claude.com/en/docs/claude-code),
  [Codex CLI](https://github.com/openai/codex), [Kimi Code](https://github.com/MoonshotAI/kimi-code),
  or any agent you can paste a prompt into
- Optional, for external review: `GEMINI_API_KEY` and/or `OPENAI_API_KEY`

## Quick start

```bash
git clone https://github.com/YoannDL/deep-plan-universal.git ~/deep-plan-universal

cd your-project
mkdir -p planning
cp ~/deep-plan-universal/examples/password-reset/spec.md planning/password-reset.md   # or write your own

~/deep-plan-universal/scripts/deep-plan.sh planning/password-reset.md
```

The script checks your environment, creates (or resumes) a planning session in
`planning/`, detects your agent and hands it the workflow prompt. Add `--auto` to
launch the agent's headless mode directly (`claude -p`, `codex exec`, `kimi -p`).

## Example run

Real output from a clean Alpine container (bash 5, no agent installed, no API keys),
using the sample spec in [`examples/password-reset/`](examples/password-reset/).
With no agent detected, the script prints the prompt to paste:

```text
$ /opt/deep-plan-universal/scripts/deep-plan.sh planning/password-reset.md --review-mode skip
═══════════════════════════════════════════════════════════════
  Deep-Plan Universal
  Detected Agent: unknown
═══════════════════════════════════════════════════════════════

🔍 Validating environment...
✅ Environment validated
   Gemini: not configured
   OpenAI: not configured

📋 Setting up planning session...
   Mode: new
   Planning directory: /home/demo/my-app/planning

🚀 Preparing workflow...
═══════════════════════════════════════════════════════════════
  No supported agent detected. Paste this prompt into your AI agent:
═══════════════════════════════════════════════════════════════

You are executing the deep-plan implementation planning workflow.

DETECTED AGENT: unknown
MODE: new
PLANNING DIRECTORY: /home/demo/my-app/planning
SPEC FILE: /home/demo/my-app/planning/password-reset.md
RESEARCH: ask
REVIEW MODE: skip

WORKFLOW PHASES:

Phase 1: Research (if enabled)
[... phases 2-6 trimmed ...]
Phase 7: Section Splitting
- Read /opt/deep-plan-universal/references/section-index.md FIRST
- Create sections/index.md with SECTION_MANIFEST
- Generate section files

Start by reading the spec file and asking about research preferences.

✅ Deep-plan initiated successfully
```

Once the agent has written `sections/index.md` (here, the sample one), one prompt
file is generated per section:

```text
$ /opt/deep-plan-universal/scripts/checks/generate-sections.sh --planning-dir planning
{
  "success": true,
  "section_count": 4,
  "sections": [
    "section-01-data-model.md",
    "section-02-request-endpoint.md",
    "section-03-reset-endpoint.md",
    "section-04-rate-limiting.md"
  ],
  "prompts_dir": "/home/demo/my-app/planning/sections/.prompts",
  "parallel": false,
  "swarm_size": 3
}
$ find planning -type f | sort
planning/deep_plan_config.json
planning/password-reset.md
planning/sections/.prompts/section-01-data-model.md.prompt
planning/sections/.prompts/section-02-request-endpoint.md.prompt
planning/sections/.prompts/section-03-reset-endpoint.md.prompt
planning/sections/.prompts/section-04-rate-limiting.md.prompt
planning/sections/index.md
```

## What you get

After a full run, the planning directory contains:

```text
planning/
├── password-reset.md            # your spec
├── deep_plan_config.json        # session state (used to resume)
├── claude-research.md           # research findings (if enabled)
├── claude-interview.md          # interview Q&A
├── claude-spec.md               # synthesized spec
├── claude-plan.md               # the implementation plan
├── claude-integration-notes.md  # how review feedback was handled
├── claude-plan-tdd.md           # test plan
└── sections/
    ├── index.md                 # SECTION_MANIFEST + dependency table
    ├── section-01-data-model.md
    ├── section-02-request-endpoint.md
    └── ...
```

See [`examples/password-reset/`](examples/password-reset/) for a sample spec and section index.

## Options

```text
deep-plan.sh <spec.md> [--auto] [--research|--no-research] [--review-mode MODE]

  --auto              Non-interactive: run the agent's headless command
  --research          Enable research phase
  --no-research       Skip research phase
  --review-mode       external_llm | subagent | skip   (default: external_llm)
```

| Variable | Purpose |
|---|---|
| `DEEP_PLAN_AGENT` | Force the agent: `claude`, `codex`, `kimi` or `unknown` |
| `GEMINI_API_KEY` / `OPENAI_API_KEY` | Enable external review |
| `DEEP_PLAN_GEMINI_MODEL` | Gemini review model (default `gemini-4-carbon`) |
| `DEEP_PLAN_OPENAI_MODEL` | OpenAI review model (default `gpt-6.2-sol`) |
| `DEEP_PLAN_MAX_OUTPUT_TOKENS` | Review length limit (default `16384`) |
| `DEEP_PLAN_HTTP_TIMEOUT` | Review request timeout in seconds (default `300`) |
| `DEEP_PLAN_TEST_KEYS=1` | Check API keys against the provider on startup |

**Agent detection** order: `DEEP_PLAN_AGENT`; then the agent you are running inside
(`CLAUDECODE` for Claude Code, `CODEX_SANDBOX`/`CODEX_SESSION` for Codex); then the
first installed CLI among `codex`, `kimi`, `claude`. With none, the prompt is printed
for you to paste.

## Using it with each agent

- **Claude Code**: run the script from Claude Code's shell, or paste the printed prompt.
- **Codex CLI**: copy [`AGENTS.md`](AGENTS.md) into your project root; Codex reads it
  automatically. Then run the script, or ask Codex to "run the deep-plan workflow on
  planning/my-feature.md".
- **Kimi Code**: run the script; with `--auto` it calls `kimi -p`.

## Scripts

| Script | Does |
|---|---|
| `scripts/deep-plan.sh` | Entry point: validate, set up session, hand off to the agent |
| `scripts/checks/validate-env.sh` | Check tools and API keys; JSON report |
| `scripts/checks/setup.sh` | Create or resume a session (`--force` to restart); JSON result |
| `scripts/checks/generate-sections.sh` | Write one prompt per section listed in `sections/index.md` |
| `scripts/llm_clients/review.sh` | Send the plan to Gemini or OpenAI for review |

### Security notes

- API keys are sent only in request headers (`x-goog-api-key`, `Authorization: Bearer`)
  via a curl config read from stdin. They never appear in URLs, on the command line or in
  the process list. Keys with unexpected characters are rejected.
- Section names from the manifest must match `section-NN-[A-Za-z0-9._-]+.md`, so a
  manifest cannot write files outside the planning directory.
- The plan file is sent to the external review provider you choose. Use
  `--review-mode skip` for plans that must not leave your machine.

## Development

```bash
# tests use stubs for curl and the agent CLIs: no network, no API keys
git clone --depth 1 --branch v1.11.1 https://github.com/bats-core/bats-core.git /tmp/bats
/tmp/bats/bin/bats tests
shellcheck scripts/*.sh scripts/*/*.sh tests/*.bash tests/stubs/*
```

CI runs shellcheck and the bats suite on Ubuntu and macOS. See [CHANGELOG.md](CHANGELOG.md).

## Relationship to the original deep-plan

| Original plugin | This port |
|---|---|
| Python scripts run with `uv` | Bash scripts (bash 3.2+, `jq`, `curl`) |
| Claude Code only, as a plugin | Claude Code, Codex CLI, Kimi Code, or paste-in |
| `SKILL.md` | `AGENTS.md` |
| `Task()` subagents | The agent's own subagents, or one section at a time |

## Credits

- Original [deep-plan](https://github.com/piercelamb/deep-plan) by Pierce Lamb (MIT).
- Multi-agent shell port by Yoann Lutchmeenaraidoo.

## License

[MIT](LICENSE). Copyright (c) 2025 Pierce Lamb, Copyright (c) 2026 Yoann Lutchmeenaraidoo.
