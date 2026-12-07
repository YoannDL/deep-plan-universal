# External Review Reference

## Purpose

Get independent feedback on the implementation plan from another LLM before investing in implementation.

## Review Providers

### Gemini (Google)
- **Strengths**: Architecture, scalability, edge cases
- **Model**: `gemini-4-carbon` by default; set `DEEP_PLAN_GEMINI_MODEL` to change it
- **Auth**: `GEMINI_API_KEY` (sent in the `x-goog-api-key` header)

### OpenAI (ChatGPT)
- **Strengths**: Code structure, patterns, testing
- **Model**: `gpt-6.2-sol` by default; set `DEEP_PLAN_OPENAI_MODEL` to change it
- **Auth**: `OPENAI_API_KEY` (sent as `Authorization: Bearer`)

### Subagent/Local Review
- **When**: No external API keys available
- **How**: Spawn a separate agent instance with review prompt
- **Trade-off**: Less independent but still valuable

## Review Process

### 1. Submit for Review

```bash
# Gemini
bash scripts/llm_clients/review.sh \
    --plan claude-plan.md \
    --provider gemini \
    --output reviews/gemini-review.md

# OpenAI  
bash scripts/llm_clients/review.sh \
    --plan claude-plan.md \
    --provider openai \
    --output reviews/openai-review.md
```

### 2. Analyze Feedback

Read review output and categorize:
- **Critical**: Must address (security, correctness)
- **Important**: Should address (maintainability, clarity)
- **Optional**: Nice to have (suggestions, alternatives)
- **Disagree**: Reviewer misunderstood or wrong context

### 3. Integration Decision

Document in `claude-integration-notes.md`:

```markdown
# Review Integration Notes

## Gemini Review

### Accepted
- [Change 1]: Rationale
- [Change 2]: Rationale

### Rejected
- [Suggestion]: Reason for rejection

### OpenAI Review

### Accepted
...

### Rejected
...

## Integrated Changes Summary
- [Summary of all changes made to plan]
```

### 4. Update Plan

Apply accepted changes to `claude-plan.md`.

## Review Prompt Template

The review prompt sent to external LLMs:

```markdown
You are a senior software architect reviewing an implementation plan.

Review the following plan and provide feedback on:
1. **Architecture** - Is the design sound and scalable?
2. **Completeness** - Are there missing requirements or edge cases?
3. **Security** - Are there security concerns?
4. **Performance** - Any performance bottlenecks or concerns?
5. **Testing** - Is the testing strategy adequate?
6. **Feasibility** - Is this implementable in reasonable time?

Format your response as:

## Summary
Brief overall assessment (2-3 sentences)

## Strengths
What's good about this plan (be specific)

## Concerns
Potential issues or risks (categorized by severity)

## Suggestions
Specific improvements with rationale

## Questions
Anything that needs clarification from the author

---

[PASTE PLAN HERE]
```

## Multiple Reviews

If using both Gemini and OpenAI:

1. Run both reviews in parallel
2. Read both outputs
3. Look for consensus (same concern from both = important)
4. Integrate feedback holistically
5. Document which reviewer suggested what

## When to Skip Review

Skip external review when:
- No API keys configured
- Plan is small/simple (< few days work)
- Time pressure prevents review cycle
- Domain is very well understood

Even without external review, do a self-review before proceeding.

## Review Integration Tips

✅ **Do integrate**:
- Security concerns
- Missing edge cases
- Architecture improvements with clear benefit
- Testing gaps

❌ **Don't integrate blindly**:
- Suggestions that don't fit your context
- Over-engineering
- Changes that contradict explicit requirements
- Style preferences that don't affect correctness

Remember: You're the final arbiter. External reviews inform but don't dictate.
