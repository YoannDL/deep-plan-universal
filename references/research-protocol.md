# Research Protocol Reference

## When to Research

Research is optional but recommended when:
- Building something unfamiliar
- Integrating with external systems
- Need to understand existing codebase patterns
- Want to verify best practices

## Types of Research

### 1. Codebase Research

Explore existing code to understand:
- Project structure and conventions
- Existing patterns for similar features
- Test setup and patterns
- Dependencies and frameworks
- Database schema (if applicable)

**Approach**:
- Read AGENTS.md if exists
- List directory structure
- Find relevant existing files
- Identify similar implementations
- Note conventions and patterns

### 2. Web Research

Search for current best practices:
- Library documentation
- Design patterns
- Security considerations
- Performance optimizations
- Community recommendations

**Approach**:
- Use web search capability
- Focus on authoritative sources
- Note version numbers (things change!)
- Prioritize recent information

## Research Output Format

Write findings to `claude-research.md`:

```markdown
# Research Findings

## Date
[Current date]

## Codebase Analysis

### Project Structure
[Description of organization]

### Relevant Files
- `path/to/file.ts` - [What it does, why relevant]

### Conventions Observed
- [Pattern 1]
- [Pattern 2]

### Existing Similar Features
- [Feature name] in `path/` - [How it works]

## Web Research

### [Topic 1]
**Source**: [URL or name]
**Key Findings**:
- [Point 1]
- [Point 2]

### [Topic 2]
...

## Implications for This Plan
- [How research affects our approach]
- [Specific recommendations]
```

## Research Decision Tree

```
Start Planning
    │
    ▼
Is this a familiar domain?
    │
    ├── YES ──▶ Skip web research
    │               │
    │               ▼
    │           Need to understand existing code?
    │               │
    │               ├── YES ──▶ Do codebase research
    │               └── NO ──▶ Skip all research
    │
    └── NO ──▶ Recommend web research
                   │
                   ▼
               User approves?
                   │
                   ├── YES ──▶ Do web research
                   │               │
                   │               ▼
                   │           Do codebase research too?
                   │               │
                   │               └── [User decides]
                   │
                   └── NO ──▶ Skip web research
```

## User Interaction

Always ask before researching:

```
I'd like to do some research before planning:

[ ] Explore existing codebase for patterns and conventions
[ ] Search web for current best practices on [technology]

Research helps create better plans aligned with your codebase and current standards.
Proceed with research? (y/n/choose)
```

## Time Box

Research should be time-boxed:
- Codebase research: 5-10 minutes
- Web research: 5-10 minutes
- Total: Max 20 minutes before moving to interview

It's better to have a good plan with some gaps than to research indefinitely.
