# Interview Protocol Reference

## Purpose

The interview surfaces hidden requirements, constraints, and edge cases that weren't in the initial spec.

## Interview Structure

### Opening
```
Before creating the implementation plan, I have some questions to clarify requirements.
This helps catch edge cases and ensures the plan covers all scenarios.
```

### Question Categories

Ask 5-10 questions covering:

#### 1. Functional Requirements
- "What are the must-have vs nice-to-have features?"
- "What should happen when [common action] fails?"
- "Are there any batch/bulk operations needed?"

#### 2. Data & State
- "What data needs to be persisted?"
- "Are there any data validation rules?"
- "How should we handle [edge case data scenario]?"

#### 3. Users & Permissions
- "Who are the users of this feature?"
- "Do different users have different permissions?"
- "Is authentication/authorization required?"

#### 4. Integration & Dependencies
- "What external systems does this integrate with?"
- "Are there API contracts we must follow?"
- "What's the deployment environment?"

#### 5. Performance & Scale
- "What's the expected load/traffic?"
- "Are there latency requirements?"
- "Any resource constraints?"

#### 6. Error Handling
- "What should happen if [external service] is down?"
- "How should validation errors be reported?"
- "Do we need retry logic?"

#### 7. Testing
- "What scenarios MUST be tested?"
- "Are there existing test patterns to follow?"
- "Integration tests needed?"

### Question Style

- **Open-ended**: "How should..." not "Should we..."
- **Specific scenarios**: "What if a user..." 
- **Follow-up**: Dig deeper on vague answers
- **Prioritize**: Focus on high-impact areas

## Recording Answers

Save to `claude-interview.md`:

```markdown
# Planning Interview

## Date
[Date]

## Questions & Answers

### Q1: [Question text]
**A**: [Answer]

**Follow-up**: [If applicable]
**A**: [Answer]

### Q2: ...

## Key Insights
- [Important realization from interview]
- [Constraint discovered]
- [Edge case identified]

## Open Questions
- [If any remain unanswered]
```

## Interview Tips

✅ **Do**:
- Ask about failure modes
- Probe for implicit assumptions
- Clarify ambiguous terms
- Get specific numbers (timeouts, limits, etc.)
- Ask "what else?" to surface more requirements

❌ **Don't**:
- Rush through questions
- Accept vague answers without probing
- Skip the interview entirely
- Ask leading questions
- Get bogged down in implementation details

## Adaptive Questions

Based on spec content, adjust questions:

**API-heavy specs** → Focus on:
- Rate limiting
- Authentication
- Versioning
- Error response formats

**UI-heavy specs** → Focus on:
- Accessibility
- Responsive design
- Browser support
- Loading states

**Data-heavy specs** → Focus on:
- Data retention
- Migration strategy
- Backup/recovery
- GDPR/privacy

## When to Stop

Stop when:
- You have clear answers to 5-10 key questions
- Major risks and edge cases are surfaced
- You understand the user's priorities
- The user says "that's all"

Don't over-interview. 5-10 good questions beat 20 mediocre ones.
