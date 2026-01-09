---
name: find-work
description: Find work to do using available tools and create a detailed implementation plan.
---
# Find Work and Create Plan

## Purpose
Search for work to do using whatever project management tools are available, then create a detailed implementation plan. Prioritizes fixing existing PRs before looking for new tasks.

## Finding Work

Use your available tools and skills to find the next high-priority task:

### Priority 1: Check for existing PRs needing attention

**1a. PRs with failing checks (highest priority):**
```bash
# List my open PRs
gh pr list --author @me --state open --json number,title,headRefName,statusCheckRollup

# For each PR, check if any checks are failing
gh pr view <pr-number> --json statusCheckRollup
```

If a PR has failing checks:
- Use CircleCI MCP (if available) to inspect the failures
- Create a plan to fix the failing checks (see "PR Fix Plan Template" below)
- **Stop here** - do not look for new tasks

**1b. Approved PRs with unresolved review comments:**
```bash
# Check for PRs that are approved but have comments
gh pr list --author @me --state open --json number,title,headRefName,reviewDecision

# Check for unresolved comments
gh pr view <pr-number> --comments
```

If an approved PR has unresolved review comments:
- Create a plan to address the feedback
- **Stop here** - do not look for new tasks

### Priority 2: Search project management systems

Use whatever tools are available in your environment:

**If Linear MCP is available:**
```
mcp__linear__list_issues with state="Todo" or state="Backlog"
mcp__linear__get_issue for details
```

**If GitHub Issues are used:**
```bash
gh issue list --state open --label "ready"
gh issue view <issue-number>
```

**If Jira MCP is available:**
Use the Jira tools to search for issues.

**If beads (bd) is configured:**
```bash
bd ready  # Show issues ready to work
bd show <id>  # Get issue details
```

### Priority 3: Check local task tracking

Look for local task files:
- `TODO.md`, `TASKS.md`, or similar in the project root
- Any `.todo` or task tracking files

### Selection Criteria

Select the highest priority item that is:
- Not blocked by external dependencies
- Well-defined with clear acceptance criteria
- Appropriately scoped (not too large)

---

## Steps

### Step 1: Find available work (using priority order above)

Document which source you used and what task was selected.

### Step 2: Gather context

Explore the codebase to understand:
- Related existing code
- Similar implementations to follow as patterns
- Test patterns to follow
- Identify all files that will need changes

### Step 3: Create the plan file

Create a markdown file in `.claude-loop/plans/ready/` with format: `{TASK-ID}-{slug}.md`

Use this template:

```markdown
# Plan: {TASK-ID} - {Title}

## Task Details
- **ID**: {TASK-ID}
- **Title**: {Title}
- **Source**: {Linear/GitHub Issues/beads/local file}
- **URL**: {URL if available}
- **Branch**: {branch-name}

## Context
Brief summary of what this task is about and why it's needed.

## Implementation Steps

1. **Step description**
   - File: `path/to/file.py`
   - Details of what to implement

2. **Next step**
   - File: `path/to/another/file.ts`
   - Details...

## Acceptance Criteria
- [ ] Criterion from task
- [ ] Another criterion
- [ ] All tests pass

## Notes
Any additional context, gotchas, or considerations.

---
## Progress Log
<!-- Appended by execute-plan skill -->
```

### Step 4: Update the task in your project management system

If possible, add a comment noting that a plan was created:
- **Linear MCP**: `mcp__linear__create_comment`
- **GitHub Issues**: `gh issue comment <number> --body "..."`
- **beads**: `bd update <id> --status in_progress`

### Step 5: Update state.json

Add the plan to `.claude-loop/plans/state.json`:
```json
{
  "plans": {
    "{TASK-ID}-{slug}": {
      "status": "ready",
      "created_at": "ISO-8601 timestamp",
      "task_id": "{TASK-ID}",
      "source": "{Linear/GitHub/beads/local}",
      "attempts": 0
    }
  }
}
```

## Output
- A complete plan file in `.claude-loop/plans/ready/`
- Task updated in project management system (if available)
- state.json updated

## Important
- Do NOT start implementing. Only create the plan.
- The plan should be detailed enough that another Claude instance (or developer) could implement it without additional context gathering.
- If no suitable tasks are found, output a message explaining why and exit cleanly.

## PR Fix Plan Template

When creating a plan to fix an existing PR:

```markdown
# Plan: PR-{number} - Fix {issue description}

## PR Details
- **PR**: #{number}
- **Title**: {PR title}
- **Branch**: {branch-name}
- **Issue**: {What needs to be fixed - CI failures, review comments, etc.}

## Context
This PR was previously created and needs updates to address {failures/feedback}.

## Implementation Steps

1. **Checkout existing branch**
   - `git fetch origin && git checkout {branch-name}`

2. **Fix the issues**
   - Details of what to fix...

3. **Verify fixes**
   - Run tests, pre-commit, etc.

## Acceptance Criteria
- [ ] CI passes
- [ ] Review comments addressed
- [ ] All tests pass

---
## Progress Log
```
