---
name: recover-failed
description: Analyze a failed plan and recover by fixing, replanning, or documenting blockers.
---
# Recover Failed Plan

## Purpose
Analyze why a plan failed and either fix the issue or create a revised plan.

## Input
Plan file path is provided as argument.

## When This Runs
- A plan exists in `.claude-loop/plans/failed/` directory

## Steps

### Phase 1: Understand the Failure

1. **Read the failed plan file** including the progress log at the bottom

2. **Check task status in project management system (if available)**:
   - **Linear MCP**: `mcp__linear__get_issue` and `mcp__linear__list_comments`
   - **GitHub Issues**: `gh issue view <number>`
   - **beads**: `bd show <id>`

3. **Analyze failure reason**:
   - Did tests fail? Which ones?
   - Did linting/formatting fail? What errors?
   - Was the plan itself flawed?
   - Were there unexpected dependencies?
   - Did the codebase change since planning?

4. **Check git state**:
   - Is there a branch with partial work?
   - What commits exist on the branch?
   - Can we salvage any of the work?

5. **Check if the issue is fixable**:
   - Simple fix (< 30 min of work)? → Fix it
   - Complex issue? → Create revised plan
   - Fundamental blocker? → Document and skip

### Phase 2: Take Recovery Action

**Option A: Simple Fix**
If the failure was due to something simple (typo, missing import, minor test fix):
1. Check out the existing branch
2. Make the fix
3. Run verification (tests, linting)
4. If passes, move plan back to `in-progress/` and continue execution
5. If fails again, proceed to Option B

**Option B: Revised Plan**
If the original plan was flawed or incomplete:
1. Create a new plan file incorporating lessons learned
2. Reference the failed plan: `Previous attempt: <failed-plan-name>`
3. Document what went wrong and how the new plan addresses it
4. Move new plan to `ready/`
5. Archive failed plan (don't delete - useful for learning)

**Option C: Skip and Document**
If the task is blocked by something outside our control:
1. Add detailed notes to the failed plan explaining why
2. Update task in project management system with blocker information:
   - **Linear MCP**: `mcp__linear__create_comment`
   - **GitHub Issues**: `gh issue comment <number> --body "Blocked: ..."`
   - **beads**: `bd update <id> --status blocked`
3. Move to `.claude-loop/plans/blocked/` directory
4. The loop will skip this and find other work

### Phase 3: Update State

5. **Update progress file**:
   ```
   === Session {timestamp} ===
   Plan: {plan-name}
   Status: Recovery attempted
   Outcome: {Fixed / Revised plan created / Blocked}
   Notes: {what was learned, what to do differently}
   ```

6. **Update state.json** with new plan status

## Failure Analysis Checklist

Before deciding on recovery action, check:

- [ ] Was the failure deterministic? (Will it fail the same way again?)
- [ ] Did main branch change since the plan was created?
- [ ] Are there flaky tests involved?
- [ ] Is this a dependency/environment issue?
- [ ] Was the original plan missing critical steps?
- [ ] Is the task itself well-defined?

## Important
- Don't retry the exact same thing more than once
- If a plan fails twice, it needs human review
- Document everything - future sessions need this context
