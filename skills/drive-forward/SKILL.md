---
name: drive-forward
description: Continue an in-progress plan or open PR by assessing current status and taking the next action.
---
# Drive Forward Plan

## Purpose
Check on and advance work for tasks that have PRs open or partial implementation.
This handles the case where a previous session created a PR but it needs updates.

## Input
Plan file path is provided as argument.

## When This Runs
- A plan exists in `in-progress/` status
- OR a task has an open PR that needs attention

## Steps

### Phase 1: Assess Current State

1. **Read the plan file** to understand what was being worked on

2. **Check task status in project management system (if available)**:
   - **Linear MCP**: `mcp__linear__get_issue` and `mcp__linear__list_comments`
   - **GitHub Issues**: `gh issue view <number>`
   - **beads**: `bd show <id>`

3. **Check GitHub PR status**:
   ```bash
   gh pr list --search "<task-id>"
   gh pr view <pr-number> --json state,reviewDecision,statusCheckRollup
   ```

4. **Check for review comments**:
   ```bash
   gh pr view <pr-number> --comments
   ```

5. **Check CI status**: Look for failing checks

6. **Check local branch state**:
   - Does the branch exist? `git branch --list "*<task-id>*"`
   - Is it up to date with main?
   - Any uncommitted changes?

### Phase 2: Determine Action

| Situation | Action |
|-----------|--------|
| PR has failing CI | Fix the failing tests/checks |
| PR has review comments | Address the review feedback |
| PR has unresolved conversations | Respond to or resolve them |
| PR approved, checks passing | Merge it |
| PR open, CI passing, awaiting review | **Move to completed/** - job done, awaiting human |
| PR is stale (conflicts with main) | Rebase and resolve conflicts |
| No PR exists but branch has work | Create the PR |
| Work incomplete | Continue implementation |

### Phase 3: Execute Action

7. **Take the appropriate action** based on the assessment

8. **Update progress file** with what was done:
   ```
   === Session {timestamp} ===
   Plan: {plan-name}
   Status: Drove forward
   Action: {what was done - e.g., "Addressed review comments", "Fixed CI"}
   PR: {pr-url}
   Next: {what still needs to happen}
   ```

9. **Update task in project management system** with a status comment if significant progress made:
   - **Linear MCP**: `mcp__linear__create_comment`
   - **GitHub Issues**: `gh issue comment <number> --body "Progress: ..."`
   - **beads**: `bd update <id> --status in_progress` (with notes)

10. **Update plan state (CRITICAL - DO NOT SKIP)** based on outcome:
    - **Always update `.claude-loop/plans/state.json`** to match the new status
    - If PR merged or awaiting review:
      - Update state.json: set status to "completed", add completed_at timestamp
      - Move plan file to `completed/`
    - If PR has issues being worked on:
      - Leave status as "in_progress" in state.json
      - Leave plan file in `in-progress/`
    - If blocked on external dependency:
      - Update state.json: set status to "blocked", add blocked_at and blocked_reason
      - Move plan file to `blocked/`
    - Example state.json update for completion:
      ```json
      "{plan-name}": {
        "status": "completed",
        "completed_at": "2026-01-08T22:00:00.000Z",
        "pr_url": "https://github.com/org/repo/pull/12345",
        ...
      }
      ```

## Single-Commit PR Workflow

When fixing CI, addressing review comments, or making any changes to an existing PR branch:

1. **Check if there's already a commit on the branch**:
   ```bash
   git log main..<branch-name> --oneline
   ```

2. **If a commit exists, amend it** instead of creating new commits:
   ```bash
   git add -A
   git commit --amend --no-edit
   git push --force-with-lease
   ```

3. **Only create a new commit** if:
   - This is the first commit on the branch
   - You're explicitly asked to create separate commits

This keeps PRs clean with a single, well-crafted commit message and makes rebasing/merging simpler.

## Important
- This skill is for CONTINUING work, not starting fresh
- If the work seems fundamentally broken:
  - Update state.json: set status to "failed", add failed_at and failure_reason
  - Move plan file to `failed/`
- Don't spend more than one iteration on the same stuck PR - escalate
- **Do NOT wait for CI to complete** - push your changes and finish the session. CI results will be checked in a future iteration if needed.
- **ALWAYS update state.json** when changing plan status - the file system move and JSON update must happen together
