# Plan Writing Reference

## Critical Rules

1. **Prose Only** - Plans are documents to be read, not code to be executed
2. **Zero Implementations** - Never write full function implementations
3. **Self-Contained** - An engineer reading only this file should understand what to build
4. **Clear Boundaries** - Each section should have a clear, focused scope

## Document Structure

### 1. Executive Summary
- One paragraph: What are we building and why?
- Key goals and success criteria
- Scope boundaries (what's in/out)

### 2. Architecture Overview
- High-level system diagram (describe in text)
- Key components and their relationships
- Data flow
- Technology choices with rationale

### 3. Component Breakdown
For each major component:
- **Purpose**: What it does
- **Responsibilities**: What it owns
- **Interfaces**: How others interact with it
- **Dependencies**: What it needs
- **Key Decisions**: Why designed this way

### 4. Data Model
- Entities and their relationships
- Key fields and types
- Validation rules
- Persistence strategy

### 5. API Design
- Endpoint paths
- HTTP methods
- Request/response schemas (describe, don't code)
- Authentication/authorization
- Error scenarios

### 6. Implementation Phases
Logical order of development:
1. Foundation/setup
2. Core functionality
3. Integration points
4. Edge cases and polish
5. Testing infrastructure

### 7. Key Decisions
Document major choices:
- Decision made
- Alternatives considered
- Rationale
- Trade-offs accepted

### 8. Risks and Mitigations
- Technical risks
- Integration risks
- Mitigation strategies

### 9. Testing Strategy
- Unit testing approach
- Integration testing
- End-to-end scenarios
- Performance testing (if applicable)

## Writing Tips

- Use clear, concise language
- Prefer bullet points over paragraphs for lists
- Include "why" not just "what"
- Assume the reader is unfamiliar with the codebase
- Be specific about interfaces and contracts
- Don't hand-wave - be concrete about behavior

## Example Snippet

```markdown
## Authentication Service

### Purpose
Manages user identity verification and session state.

### Responsibilities
- Validate credentials against database
- Generate and validate JWT tokens
- Handle token refresh
- Manage session expiration

### Interfaces
- `authenticate(credentials)` → returns auth result + tokens
- `validateToken(token)` → returns decoded payload or error
- `refreshToken(refreshToken)` → returns new token pair

### Key Decisions
- **JWT over sessions**: Enables stateless auth for horizontal scaling
- **Access + refresh tokens**: Balance security (short access) with UX (seamless refresh)
- **RSA signing**: Allows token validation without secret sharing

### Dependencies
- User database (read-only)
- Redis (for token blacklist)
- Key management service (for signing keys)
```

## Anti-Patterns to Avoid

❌ **Don't**: Include code blocks with full implementations
✅ **Do**: Describe behavior, interfaces, and structure

❌ **Don't**: Assume knowledge of existing code
✅ **Do**: Explain context and references

❌ **Don't**: Skip the "why" 
✅ **Do**: Document rationale for key decisions

❌ **Don't**: Make sections interdependent
✅ **Do**: Design so sections can be implemented in any order
