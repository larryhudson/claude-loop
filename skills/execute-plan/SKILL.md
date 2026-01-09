---
name: execute-plan
description: Execute a ready plan end-to-end, including implementation, verification, PR creation, and task updates.
---
# Execute Ready Plan

## Purpose
Execute an implementation plan that was previously created, following all steps precisely.

## Input
Plan file path is provided as argument.

## Steps

### Phase 0: Session Startup Verification (CRITICAL)

Before doing ANY implementation work:

1. **Check git state**
   - Run `git status` - working directory MUST be clean
   - If dirty, investigate and either commit or stash changes
   - Run `git log -3 --oneline` to understand recent context

2. **Read progress history**
   - Read `.claude-loop/claude-progress.txt` to understand what happened in recent sessions
   - Check for any warnings or notes about this task/feature

3. **Verify dev environment**
   Detect and run appropriate setup for the project:
   - If `pyproject.toml` exists: `poetry install` or `pip install -e .`
   - If `package.json` exists: `npm install` or `yarn install`
   - If `Gemfile` exists: `bundle install`
   - If `go.mod` exists: `go mod download`
   - If `Cargo.toml` exists: `cargo build`

4. **Check for orphaned work**
   - Does the branch already exist? `git branch -a | grep <branch-name>`
   - If yes, check its state - may have partial work from a previous failed session

Only proceed to Phase 1 after ALL verification steps pass.

---

### Phase 1: Setup

1. **Read and understand the plan**
   - Parse the plan markdown file
   - Extract task ID, branch name, and implementation steps

2. **Set up the branch**
   - Ensure you're on main with latest: `git checkout main && git pull`
   - Create/checkout the feature branch specified in the plan
   - `git checkout -b <branch-name>` or `git checkout <branch-name>`

3. **Mark plan as in-progress (CRITICAL - DO NOT SKIP)**
   - Update `.claude-loop/plans/state.json`:
     - Set status to "in_progress"
     - Add started_at timestamp (ISO-8601 format)
     - Increment attempts counter
   - Move plan file from `.claude-loop/plans/ready/` to `.claude-loop/plans/in-progress/`
   - Example state.json update:
     ```json
     "{plan-name}": {
       "status": "in_progress",
       "started_at": "2026-01-08T21:00:00.000Z",
       "attempts": 1,
       ...
     }
     ```

### Phase 2: Implementation

4. **Implement each step**
   - Follow the implementation steps in order
   - After each step, verify it works (run relevant tests if specified)
   - If a step fails, add details to the progress log and continue if possible

### Phase 3: Verification (CRITICAL - DO NOT SKIP)

5. **Run quality checks**
   - If pre-commit is configured: `pre-commit run --all-files`
   - Run linters appropriate for the project
   - Fix any issues that arise - do NOT proceed until clean
   - Run relevant tests for the project

6. **Verify acceptance criteria**
   - Go through EACH acceptance criterion in the plan
   - Actually verify it works - don't assume
   - For API changes: make actual API calls to verify

   **For frontend changes: Use Chrome DevTools MCP to test in the browser (if available)**
   - Use `mcp__chrome-devtools__navigate_page` to open the relevant page
   - Use `mcp__chrome-devtools__take_snapshot` to inspect page state
   - Use `mcp__chrome-devtools__click`, `mcp__chrome-devtools__fill` to interact
   - Use `mcp__chrome-devtools__list_console_messages` to check for errors
   - Always take a fresh snapshot after each action as UIDs change

   **STOP CONDITIONS** - Do not proceed if:
   - Any test fails
   - Linting/formatting fails
   - Any acceptance criterion is not met
   - You're uncertain if something works

   If stopped: Document what's broken in the progress log and move plan to `failed/`.

---

### Phase 4: Commit and PR

7. **Create commit and push**
   - Stage all changes: `git add -A`
   - Check if there's already a commit on this branch:
     ```bash
     git log main..<branch-name> --oneline
     ```
   - **If no existing commits**: Create new commit with a descriptive message
   - **If commit already exists** (e.g., from a previous failed session): Amend it:
     ```bash
     git commit --amend --no-edit
     git push --force-with-lease
     ```
   - Push to remote: `git push -u origin <branch-name>`

8. **Create draft PR**
   - Use `gh pr create --draft --fill-verbose` to auto-fill from commit
   - Output the PR URL
   - **Do NOT wait for CI to complete** - move straight to finalization

---

### Phase 5: Finalization

9. **Update progress file**
   - Append to `.claude-loop/claude-progress.txt`:
   ```
   === Session {timestamp} ===
   Plan: {plan-name}
   Status: Completed
   PR: {pr-url}
   Notes: {brief summary of what was done, any gotchas for future sessions}
   ```

10. **Update plan state (CRITICAL - DO NOT SKIP)**
    - Update `.claude-loop/plans/state.json`:
      - Set status to "completed"
      - Add pr_url
      - Add completed_at timestamp (ISO-8601 format)
    - Move plan file from `.claude-loop/plans/in-progress/` to `.claude-loop/plans/completed/`
    - Example state.json update:
      ```json
      "{plan-name}": {
        "status": "completed",
        "completed_at": "2026-01-08T22:00:00.000Z",
        "pr_url": "https://github.com/org/repo/pull/12345",
        ...
      }
      ```

11. **Update task in project management system (if available)**
    - **Linear MCP**: `mcp__linear__create_comment` with PR link
    - **GitHub Issues**: `gh issue comment <number> --body "PR: ..."`
    - **beads**: `bd close <id> --reason "PR created"`

## Error Handling
- If implementation fails partway through:
  - Document what was completed in the progress log
  - Update `.claude-loop/plans/state.json`:
    - Set status to "failed"
    - Add failed_at timestamp (ISO-8601 format)
    - Add failure_reason with brief description
  - Move plan file to `.claude-loop/plans/failed/`
  - Exit with non-zero status

## Output
- Code changes committed and pushed
- Draft PR created
- Plan file moved to completed with progress log
- Task updated in project management system
