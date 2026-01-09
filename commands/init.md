---
description: Initialize the Claude loop in the current project
---
# Initialize Claude Loop

Run the init script to set up the `.claude-loop/` directory structure in this project.

```bash
# Find the plugin scripts directory and run init
PLUGIN_DIR=$(dirname $(dirname $(which claude-loop.sh 2>/dev/null || echo "$HOME/github.com/larryhudson/claude-loop/scripts/claude-loop.sh")))
"$PLUGIN_DIR/scripts/init-loop.sh"
```

This will create:
- `.claude-loop/plans/` directories (ready, in-progress, completed, failed, blocked)
- `.claude-loop/plans/state.json` for plan metadata
- `.claude-loop/claude-progress.txt` for session summaries
- Add `.claude-loop/` to `.gitignore`

After initialization, you can start the loop with `/claude-loop:start`.
