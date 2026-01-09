---
name: loop-orchestrator
description: Start, monitor, and manage the Claude autonomous loop running in the background.
---
# Loop Orchestrator

## Purpose
Orchestrate the Claude autonomous loop - start it in the background, monitor progress, and inspect what it's doing.

## What is the Claude Loop?

The Claude Loop (`.claude-loop/`) is an autonomous agent system that runs Claude Code in a continuous loop to work through tasks. It operates without human intervention, finding work, creating plans, implementing code, and opening PRs.

### How It Works

The loop follows a **plan-based workflow** with these states:

```
┌─────────┐    ┌────────────┐    ┌───────────┐    ┌───────────┐
│  ready  │ -> │in-progress │ -> │ completed │    │  blocked  │
└─────────┘    └────────────┘    └───────────┘    └───────────┘
                     │                                  ↑
                     v                                  │
               ┌──────────┐                            │
               │  failed  │ ───────────────────────────┘
               └──────────┘
```

### Priority Order (each iteration)

1. **Recover failed plans** - Fix or replan failed work
2. **Drive forward in-progress** - Continue existing work, handle PR reviews
3. **Execute ready plans** - Implement a queued plan
4. **Find new work** - Search for tasks to work on

### Key Files

| File | Purpose |
|------|---------|
| `.claude-loop/claude-loop.log` | Iteration logs (mode, timing, errors) |
| `.claude-loop/claude-loop.pid` | PID of running loop |
| `.claude-loop/claude-progress.txt` | Human-readable session summaries |
| `.claude-loop/plans/state.json` | Plan metadata and status |
| `.claude-loop/plans/ready/` | Plans queued for execution |
| `.claude-loop/plans/in-progress/` | Currently executing plan |
| `.claude-loop/plans/completed/` | Successfully finished plans |
| `.claude-loop/plans/failed/` | Plans that need recovery |
| `.claude-loop/plans/blocked/` | Plans waiting on external factors |

### Safety Features

- **Max iterations**: Stops after 20 iterations (configurable)
- **Circuit breaker**: Stops after 3 consecutive failures
- **Exponential backoff**: Waits longer between retries on failure
- **Single in-progress**: Only one plan executes at a time

## Quick Commands

### Initialize loop in a project (first time)
```bash
# From the plugin scripts directory
init-loop.sh
```

### Check if loop is running
```bash
status.sh
```

### Start loop in background
```bash
nohup claude-loop.sh > .claude-loop/claude-loop.out 2>&1 &
echo $! > .claude-loop/claude-loop.pid
```

### Stop the loop
```bash
kill $(cat .claude-loop/claude-loop.pid) 2>/dev/null && echo "Stopped" || echo "Not running"
```

### View recent log activity
```bash
tail -50 .claude-loop/claude-loop.log
```

### View loop conversation (what Claude is actually doing)
```bash
# This shows the most recent loop session (not your current session)
view-conversation.sh 50
```

## Monitoring Workflow

When asked to monitor the loop, follow these steps:

### 1. Check if loop is running
```bash
if [ -f .claude-loop/claude-loop.pid ] && kill -0 $(cat .claude-loop/claude-loop.pid) 2>/dev/null; then
    echo "Loop is running (PID: $(cat .claude-loop/claude-loop.pid))"
else
    echo "Loop is NOT running"
fi
```

### 2. Check loop status
```bash
status.sh
```

### 3. View recent log entries
```bash
tail -30 .claude-loop/claude-loop.log
```

### 4. Inspect what Claude is doing in the loop
Use the helper script to view the loop's conversation:
```bash
view-conversation.sh 100
```

This shows the last 100 lines of the loop's conversation, excluding your current session.

### 5. Check progress file
```bash
cat .claude-loop/claude-progress.txt
```

## Periodic Monitoring

To check on the loop every few minutes:

1. **Quick health check**: `tail -10 .claude-loop/claude-loop.log`
2. **See current activity**: `view-conversation.sh 30`
3. **Check plans status**: `status.sh`

## Understanding the Output

### Log file entries
- `=== Starting iteration N of M ===` - New iteration beginning
- `Mode: execute/plan/drive-forward/recover` - What the loop is doing
- `Failure count: N` - Consecutive failures (stops at 3)

### Conversation file
- Shows actual Claude messages and tool calls
- `[tool_use]` entries show what commands Claude is running
- `[tool_result]` shows the output
- Look for error messages or repeated patterns

## Troubleshooting

### Loop stopped unexpectedly
1. Check `tail -100 .claude-loop/claude-loop.log` for errors
2. Check `.claude-loop/claude-loop.out` for crash output
3. Look at recent conversation for what went wrong

### Loop is stuck
1. View conversation to see where it's spinning
2. Check `.claude-loop/plans/in-progress/` for stuck plans
3. May need to manually move plans to `failed/` or `completed/`

### Loop keeps failing
1. Check `consecutive_failures` in log
2. Look at `.claude-loop/plans/failed/` for problematic plans
3. Review the plan files' progress logs for failure reasons
