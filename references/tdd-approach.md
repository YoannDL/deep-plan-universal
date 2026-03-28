# TDD Approach Reference

## Purpose

Define test structure and key test cases before implementation to ensure testability is designed in.

## TDD Plan Structure

Create `claude-plan-tdd.md` mirroring the structure of `claude-plan.md`:

```markdown
# TDD Plan: [Project Name]

## Test Strategy Overview

### Testing Levels
- **Unit**: Individual functions/classes
- **Integration**: Component interactions
- **E2E**: Full user workflows

### Test Organization
- Test files mirror source structure
- Naming: `[source].test.[ext]` or `test_[source].[ext]`

### Test Data
- [Approach to fixtures/factories/mocks]

---

## Section 1: [Component Name]

### Unit Tests

#### [Function/Class Name]
```
✓ should [expected behavior] when [condition]
✓ should [expected behavior] when [edge case]
✓ should throw [error] when [invalid input]
```

#### [Another Function]
```
✓ should ...
```

### Integration Tests

#### [Feature Name]
```
✓ should [outcome] when [action] with [valid data]
✓ should [error outcome] when [action] with [invalid data]
✓ should [outcome] when [external dependency] fails
```

---

## Section 2: [Next Component]
...

## E2E Test Scenarios

### Scenario 1: [User Workflow]
1. [Step 1]
2. [Step 2]
3. [Expected outcome]

### Scenario 2: [Error Handling]
...

## Test Coverage Goals

- [ ] Core business logic: 100%
- [ ] API endpoints: All paths tested
- [ ] Error handling: All error cases
- [ ] Edge cases: Documented boundary conditions
```

## Test Case Format

Each test case should be:
- **Atomic**: Tests one thing
- **Independent**: No order dependency
- **Repeatable**: Same result every time
- **Clear**: Name describes what's being tested

### Good Test Names
```
✓ should calculate total with tax for valid items
✓ should reject checkout with expired credit card
✓ should send notification when order status changes to shipped
```

### Poor Test Names
```
✗ test1
✗ checkout works
✗ notification test
```

## Coverage Areas

### Must Test
- Happy path (normal operation)
- Validation errors
- Authentication failures
- Authorization failures
- External service failures
- Data not found
- Duplicate data
- Boundary conditions

### Should Test
- Performance characteristics
- Race conditions
- Concurrent access
- Resource exhaustion

### Might Test
- Extreme scale scenarios
- Malicious input attempts
- Browser/device variations (UI)

## Test Stubs, Not Implementations

In the TDD plan, define WHAT to test, not HOW to implement the tests.

✅ **Do**:
```
✓ should validate email format
✓ should hash password before storage
✓ should return 404 for non-existent user
```

❌ **Don't**:
```javascript
// Don't write actual test code
test('should validate email', () => {
    expect(validateEmail('bad')).toThrow();
});
```

## Linking to Plan Sections

Reference the TDD plan in section files:

```markdown
## Tests
See claude-plan-tdd.md:
- Section 3.1: Unit tests for validation
- Section 5.2: Integration tests for API
```

## Test-First Mindset

The TDD plan helps you:
1. Think about verification before coding
2. Design for testability
3. Catch missing requirements early
4. Ensure coverage is intentional

Don't skip this step - untested code is broken code waiting to happen.
