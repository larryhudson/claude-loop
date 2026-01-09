---
description: Stop the running Claude loop
---
# Stop Claude Loop

Stop the autonomous loop if it's running.

```bash
if [ -f .claude-loop/claude-loop.pid ]; then
    pid=$(cat .claude-loop/claude-loop.pid)
    if kill -0 "$pid" 2>/dev/null; then
        kill "$pid"
        echo "Stopped loop (PID: $pid)"
        rm .claude-loop/claude-loop.pid
    else
        echo "Loop not running (stale PID file)"
        rm .claude-loop/claude-loop.pid
    fi
else
    echo "No PID file found - loop may not be running"
fi
```

## Notes

- The loop will finish its current iteration before stopping
- Any in-progress plan will remain in `.claude-loop/plans/in-progress/`
- You can restart with `/claude-loop:start`
