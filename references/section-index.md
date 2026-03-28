# Section Index Reference

## Purpose

The section index defines how the implementation plan is split into parallelizable, self-contained units.

## SECTION_MANIFEST Format

The manifest is a JSON array in an HTML comment at the top of `sections/index.md`:

```markdown
<!-- SECTION_MANIFEST: ["section-01-setup.md", "section-02-core.md", "section-03-api.md"] -->

# Section Index

...
```

**CRITICAL**: The manifest MUST be the first line and follow this exact format.

## Naming Convention

- Format: `section-NN-descriptive-name.md`
- NN: Two-digit sequential number (01, 02, 03...)
- Name: kebab-case description of contents

Examples:
- `section-01-project-setup.md`
- `section-02-database-schema.md`
- `section-03-auth-middleware.md`

## Section Content Structure

Each section file should include:

```markdown
# Section N: Title

## Scope
What this section covers and what it explicitly does NOT cover.

## Implementation Details
### Component/Feature Name
- Key implementation points
- Algorithm or approach
- Important considerations

## File Structure
- `path/to/file.ext` - Purpose
- `path/to/another.ts` - Purpose

## Code Structure
### Key Functions/Classes
- `functionName(params)` → returns, behavior
- `ClassName` - responsibilities

## Dependencies
- Depends on: Section X (for Y)
- Required by: Section Z

## Tests
Reference to tests from claude-plan-tdd.md that verify this section.

## Integration Points
How this section connects to other parts of the system.
```

## Section Boundaries

Good sections are:
- **Self-contained**: Can be understood without reading other sections
- **Focused**: Covers one logical component or feature
- **Sized appropriately**: Can be implemented in a few hours to a day
- **Independently testable**: Has clear success criteria

## Example Section Manifest

```markdown
<!-- SECTION_MANIFEST: [
    "section-01-project-setup.md",
    "section-02-database-models.md", 
    "section-03-auth-core.md",
    "section-04-auth-api.md",
    "section-05-user-profile.md"
] -->

# Section Index

This implementation is split into 5 sections:

1. **Project Setup** - Dependencies, configuration, folder structure
2. **Database Models** - Schema, migrations, seed data
3. **Auth Core** - JWT logic, password hashing, validation
4. **Auth API** - Login, register, refresh endpoints
5. **User Profile** - Profile management, preferences

## Dependencies

```
section-01-setup
    ↓
section-02-database-models
    ↓
section-03-auth-core ←→ section-05-user-profile
    ↓
section-04-auth-api
```

## Batch Execution

Sections can be executed in batches:
- Batch 1: Sections with no dependencies (01)
- Batch 2: Sections depending on batch 1 (02)
- Batch 3: Sections depending on batch 2 (03, 05 - parallel)
- Batch 4: Sections depending on batch 3 (04)
```

## Common Mistakes

❌ **Missing manifest**: Sections won't be generated
❌ **Wrong format**: Must be JSON array in HTML comment
❌ **Wrong order**: Sections should be in dependency order
❌ **Too large**: Sections that take weeks to implement
❌ **Too small**: Sections that are just one function
❌ **Unclear boundaries**: Sections that overlap in functionality
