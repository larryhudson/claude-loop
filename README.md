# Claude Loop

An autonomous Claude Code loop system that works through tasks automatically. Works with any project and any project management system.

## What is Claude Loop?

Claude Loop runs Claude Code in a continuous loop to autonomously:
- Find work from your project management system (Linear, GitHub Issues, Jira, beads, or local files)
- Create detailed implementation plans
- Execute plans and write code
- Open pull requests
- Handle PR reviews and CI failures

It operates without human intervention, making it perfect for working through a backlog of tasks.

## Installation

### Option 1: Install from marketplace (recommended)

Add the marketplace and install the plugin:

```
/plugin marketplace add larryhudson/claude-loop
/plugin install claude-loop@claude-loop-marketplace
```

### Option 2: Clone the repository

```bash
git clone https://github.com/larryhudson/claude-loop.git ~/github.com/larryhudson/claude-loop
```

Then use as a plugin:

```bash
claude --plugin-dir ~/github.com/larryhudson/claude-loop
```

Add the scripts to your PATH for easy access:
```bash
export PATH="$PATH:$HOME/github.com/larryhudson/claude-loop/scripts"
```

## Quick Start

### 1. Initialize in your project

```bash
cd /path/to/your/project
init-loop.sh
```

This creates the `.claude-loop/` directory structure.

### 2. Start the loop

```bash
nohup claude-loop.sh > .claude-loop/claude-loop.out 2>&1 &
echo $! > .claude-loop/claude-loop.pid
```

### 3. Monitor progress

```bash
# Check status
status.sh

# View what Claude is doing
view-conversation.sh 50

# Watch the log
tail -f .claude-loop/claude-loop.log
```

### 4. Stop the loop

```bash
kill $(cat .claude-loop/claude-loop.pid)
```

## How It Works

The loop follows a **plan-based workflow**:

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

### Each iteration:

1. **Recover failed plans** - Fix or replan failed work
2. **Drive forward in-progress** - Continue existing work, handle PR reviews
3. **Execute ready plans** - Implement a queued plan
4. **Find new work** - Search for tasks to work on

### Safety features:

- **Max iterations**: Stops after 20 iterations (configurable)
- **Circuit breaker**: Stops after 3 consecutive failures
- **Exponential backoff**: Waits longer between retries on failure
- **Single in-progress**: Only one plan executes at a time

## Project Management Integration

Claude Loop is **tool-agnostic** and works with whatever project management tools you have:

| System | How Claude finds work |
|--------|----------------------|
| **GitHub** | `gh pr list`, `gh issue list` (always available) |
| **Linear** | Linear MCP tools (if configured) |
| **Jira** | Jira MCP tools (if configured) |
| **beads** | `bd ready` command (if configured) |
| **Local** | `TODO.md`, `TASKS.md`, or similar files |

Claude automatically detects which tools are available and uses them.

## Directory Structure

```
your-project/
├── .claude-loop/           # Created by init-loop.sh
│   ├── plans/
│   │   ├── ready/          # Plans queued for execution
│   │   ├── in-progress/    # Currently executing plan
│   │   ├── completed/      # Successfully finished plans
│   │   ├── failed/         # Plans that need recovery
│   │   ├── blocked/        # Plans waiting on external factors
│   │   └── state.json      # Plan metadata
│   ├── history/            # Archived conversations
│   ├── claude-progress.txt # Human-readable session summaries
│   ├── claude-loop.log     # Iteration logs
│   ├── claude-loop.out     # stdout/stderr from the loop
│   └── claude-loop.pid     # PID of running loop
```

## Skills

The plugin includes these skills that Claude uses during the loop:

| Skill | Purpose |
|-------|---------|
| `find-work` | Find tasks and create implementation plans |
| `execute-plan` | Execute a ready plan end-to-end |
| `drive-forward` | Continue in-progress work, handle PR updates |
| `recover-failed` | Analyze and recover from failed plans |
| `loop-orchestrator` | Monitor and manage the loop |

## Configuration

### Environment variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MAX_ITERATIONS` | 20 | Maximum loop iterations before stopping |

### Command-line options

```bash
claude-loop.sh --max-iterations 50
```

## Troubleshooting

### Loop stopped unexpectedly

```bash
# Check the log for errors
tail -100 .claude-loop/claude-loop.log

# Check stdout/stderr
cat .claude-loop/claude-loop.out
```

### Loop is stuck

```bash
# View what Claude is doing
view-conversation.sh 100

# Check in-progress plans
ls .claude-loop/plans/in-progress/

# Manually move stuck plan to failed
mv .claude-loop/plans/in-progress/*.md .claude-loop/plans/failed/
```

### Loop keeps failing

```bash
# Check failed plans
ls .claude-loop/plans/failed/

# Review failure reasons in plan progress logs
cat .claude-loop/plans/failed/*.md
```

## License

MIT
