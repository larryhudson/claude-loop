---
description: Start the autonomous Claude loop
---
# Start Claude Loop

Start the autonomous loop in the background. The loop will work through tasks automatically.

## Prerequisites
- Run `/claude-loop:init` first if not already initialized
- Ensure `.claude-loop/` directory exists

## Start Command

```bash
cd "$PWD"
nohup claude-loop.sh > .claude-loop/claude-loop.out 2>&1 &
echo $! > .claude-loop/claude-loop.pid
echo "Loop started with PID: $(cat .claude-loop/claude-loop.pid)"
```

## What happens next

The loop will:
1. Check for failed plans to recover
2. Drive forward any in-progress plans
3. Execute any ready plans
4. Find new work if nothing else needs attention

## Monitoring

Use `/claude-loop:status` to check on the loop, or:
- `tail -f .claude-loop/claude-loop.log` - Watch iteration logs
- `view-conversation.sh 50` - See what Claude is doing
