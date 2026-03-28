# Deep-Plan Universal

Implementation planning workflow for AI coding agents. Works with **Claude Code**, **OpenAI Codex**, and **Kimi Code**.

## Overview

Transforms vague feature requests into detailed, production-ready implementation plans through:
- **Research** - Codebase and web research
- **Interview** - Structured Q&A to surface requirements
- **External Review** - Independent feedback from other LLMs
- **TDD Plan** - Test-first design
- **Section Splitting** - Parallelizable implementation units

## Quick Start

### Prerequisites

- bash
- jq (`apt install jq` or `brew install jq`)
- curl (usually pre-installed)
- One of: Claude Code, Codex CLI, or Kimi Code

### Installation

```bash
# Clone
git clone https://github.com/yourusername/deep-plan-universal.git
cd deep-plan-universal

# Make scripts executable
chmod +x scripts/*.sh scripts/**/*.sh

# Optional: Add to PATH for easy access
export PATH="$PATH:$(pwd)/scripts"
```

### Usage

**1. Create a spec file:**
```bash
mkdir -p planning
cat > planning/my-feature.md << 'EOF'
# My Feature
Build a user authentication system with:
- Email/password login
- OAuth with Google/GitHub
- JWT token management
- Password reset flow
EOF
```

**2. Run deep-plan:**

**With Claude Code:**
```bash
# Install as plugin (if supported)
# Or use the universal entry point
./scripts/deep-plan.sh planning/my-feature.md
```

**With Codex CLI:**
```bash
# Place AGENTS.md in your project
cp AGENTS.md your-project/
cd your-project

# Run via Codex
codex exec "Run deep-plan workflow on @planning/my-feature.md"
```

**With Kimi Code:**
```bash
# Create alias
echo 'alias deep-plan="/path/to/deep-plan-universal/scripts/deep-plan.sh"' >> ~/.bashrc
source ~/.bashrc

# Run
deep-plan planning/my-feature.md
```

**3. Follow the workflow:**
- Answer interview questions
- Review external feedback (if configured)
- Approve the final plan

**4. Get implementation sections:**
After completion, your `planning/` directory will contain:
```
planning/
├── my-feature.md          # Your original spec
├── claude-research.md     # Research findings
├── claude-interview.md    # Q&A transcript
├── claude-spec.md         # Synthesized specification
├── claude-plan.md         # ★ Implementation plan
├── claude-plan-tdd.md     # Test stubs
└── sections/
    ├── index.md           # Section manifest
    ├── section-01-*.md    # Implementation sections
    └── section-02-*.md
```

## Configuration

### Environment Variables

```bash
# For external LLM review (optional)
export GEMINI_API_KEY="your-gemini-key"
export OPENAI_API_KEY="your-openai-key"

# For debugging
export DEEP_PLAN_DEBUG=1
export DEEP_PLAN_TEST_KEYS=1  # Validate API keys on startup
```

### Agent-Specific Setup

**Claude Code:**
- Works with original plugin if installed
- Otherwise use universal scripts

**Codex CLI:**
- Copy `AGENTS.md` to project root
- Codex automatically reads it for context

**Kimi Code:**
- Works out of the box with shell scripts
- Supports agent swarms for parallel section writing

## Workflow Details

### Phase 1: Research (Optional)
Explore existing code and/or search web for best practices.

### Phase 2: Interview
5-10 questions about requirements, edge cases, constraints.

### Phase 3: Spec Synthesis
Combine spec + research + interview into comprehensive document.

### Phase 4: Plan Generation
Create detailed implementation plan (prose, not code).

### Phase 5: External Review (Optional)
Get feedback from Gemini/OpenAI on the plan.

### Phase 6: TDD Plan
Define test structure mirroring the plan.

### Phase 7: Section Splitting
Divide plan into parallelizable implementation units.

## Command Reference

```bash
# Validate environment
bash scripts/checks/validate-env.sh

# Setup planning session
bash scripts/checks/setup.sh --file <spec.md>

# Generate sections
bash scripts/checks/generate-sections.sh --planning-dir <dir>

# External review
bash scripts/llm_clients/review.sh --plan <plan.md> --provider <gemini|openai>

# Main entry point
./scripts/deep-plan.sh <spec.md> [options]
```

## Options

```bash
deep-plan.sh <spec.md> [--auto] [--research|--no-research] [--review-mode <mode>]

Options:
  --auto              Non-interactive mode
  --research          Enable research phase
  --no-research       Skip research phase
  --review-mode       external_llm|subagent|skip (default: external_llm)
  --help              Show help
```

## Architecture

This universal implementation converts the original Python/uv-based Claude Code plugin to pure shell scripts that work with any AI coding agent.

### Key Adaptations

| Original (Claude) | Universal |
|-------------------|-----------|
| Python scripts | Shell scripts |
| uv run | Direct bash execution |
| Task() subagents | Parallel shell jobs or agent-native subagents |
| SKILL.md | AGENTS.md |
| JSON task files | JSON config files |

### File Structure

```
deep-plan-universal/
├── AGENTS.md              # Agent instructions (Codex)
├── scripts/
│   ├── deep-plan.sh      # Main entry point
│   ├── checks/
│   │   ├── validate-env.sh
│   │   ├── setup.sh
│   │   └── generate-sections.sh
│   └── llm_clients/
│       └── review.sh
├── references/            # Protocol documentation
│   ├── research-protocol.md
│   ├── interview-protocol.md
│   ├── plan-writing.md
│   ├── external-review.md
│   ├── tdd-approach.md
│   ├── section-index.md
│   └── section-splitting.md
└── README.md
```

## Troubleshooting

### "jq not installed"
Install jq: `apt install jq` (Ubuntu/Debian) or `brew install jq` (macOS)

### "No API keys configured"
External review is optional. Set `GEMINI_API_KEY` or `OPENAI_API_KEY` to enable, or use `--review-mode skip`.

### "Agent detection failed"
The universal script will output the workflow prompt. Copy and paste it into your AI agent manually.

## Comparison: Original vs Universal

| Feature | Original (Claude) | Universal |
|---------|-------------------|-----------|
| Claude Code | ✅ Native plugin | ✅ Works via scripts |
| Codex CLI | ❌ | ✅ AGENTS.md + exec |
| Kimi Code | ❌ | ✅ Shell scripts |
| Plugin marketplace | ✅ | ❌ (not needed) |
| Subagents | ✅ Task() | ✅ Parallel shell |
| External LLM review | ✅ | ✅ curl-based |
| Resume support | ✅ | ✅ |

## Contributing

1. Fork the repository
2. Create a feature branch
3. Test with at least 2 of: Claude, Codex, Kimi
4. Submit PR

## License

MIT - Same as original deep-plan

## Credits

- Original deep-plan by Pierce Lamb: https://github.com/piercelamb/deep-plan
- Universal adaptation for multi-agent support
