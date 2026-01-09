---
description: Check the status of the Claude loop
---
# Claude Loop Status

Check the current status of the autonomous loop.

```bash
status.sh
```

This shows:
- Whether the loop is running (and its PID)
- Count of plans in each state (ready, in-progress, completed, failed, blocked)
- Current plan being worked on (if any)
- Recent activity from the log file

## Additional monitoring commands

```bash
# Check if running
if [ -f .claude-loop/claude-loop.pid ] && kill -0 $(cat .claude-loop/claude-loop.pid) 2>/dev/null; then
    echo "Running (PID: $(cat .claude-loop/claude-loop.pid))"
else
    echo "Not running"
fi

# View recent log entries
tail -30 .claude-loop/claude-loop.log

# View loop conversation
view-conversation.sh 50

# Check progress file
cat .claude-loop/claude-progress.txt
```
