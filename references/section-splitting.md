# Section Splitting Reference

## Overview

After creating the section index, sections are generated in batches to enable parallel implementation.

## Batch Execution Strategy

### Dependency-Based Batching

```
Batch 1: Sections with no dependencies
    ↓ (all complete)
Batch 2: Sections depending only on Batch 1
    ↓ (all complete)
Batch 3: Sections depending on Batch 2
    ...
```

### Parallel Within Batch

All sections in the same batch can be written simultaneously since they have no inter-dependencies.

## Execution Flow

### For Each Batch:

1. **Start Batch**
   - Mark batch task as in_progress
   - Identify all sections in this batch

2. **Generate Prompts**
   - Create prompt file for each section
   - Prompt includes: plan context, TDD context, section requirements

3. **Execute Writers**

   **With subagents/agent swarms**:
   - Spawn parallel writers (one per section)
   - Wait for all to complete
   
   **Sequential fallback**:
   - Process sections one at a time
   - Slower but works everywhere

4. **Validate Output**
   - Verify all section files were created
   - Check file contents are valid
   - Re-run failed sections if needed

5. **Complete Batch**
   - Mark batch task complete
   - Move to next batch

## Prompt Template

Each section writer receives:

```markdown
# Section Writer Task

## Your Section
File: sections/section-NN-name.md

## Context (READ THESE FIRST)
1. Main plan: claude-plan.md
2. TDD plan: claude-plan-tdd.md  
3. Section index: sections/index.md

## Your Task
Write the complete section file for section-NN-name.md.

This section should:
- Be self-contained and understandable without other sections
- Include implementation approach, code structure, key logic
- Reference relevant tests from claude-plan-tdd.md
- NOT include full code implementations

## Dependencies
- Depends on: [list]
- Required by: [list]

## Output
Write the complete markdown content to: sections/section-NN-name.md
```

## Validation Checklist

After each batch:
- [ ] All section files exist
- [ ] Files have proper markdown structure
- [ ] SECTION_MANIFEST still matches files
- [ ] No placeholder or empty content
- [ ] Cross-references are consistent

## Error Handling

If a section fails:
1. Log the failure
2. Retry up to N times
3. If still failing, mark for manual review
4. Continue with other sections in batch

## Example Batch Execution

```bash
# Batch 1: Foundation
sections="section-01-setup.md section-02-config.md"

for section in $sections; do
    # Spawn section writer (parallel)
    write_section "$section" &
done
wait  # Wait for all to complete

# Validate
verify_sections_exist "$sections"

# Batch 2: Core (depends on Batch 1)
sections="section-03-models.md section-04-services.md"
# ... repeat
```

## Resume Support

If interrupted:
1. Check which sections already exist
2. Skip completed sections
3. Resume from incomplete batch

This is automatic - existing files are not overwritten unless requested.
