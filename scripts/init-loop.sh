#!/bin/bash

# Initialize Claude Loop in the current project directory
# Creates .claude-loop/ directory structure and adds to .gitignore

LOOP_DIR="$PWD/.claude-loop"

echo "Initializing Claude Loop in: $PWD"

# Create directory structure
mkdir -p "$LOOP_DIR/plans/ready"
mkdir -p "$LOOP_DIR/plans/in-progress"
mkdir -p "$LOOP_DIR/plans/completed"
mkdir -p "$LOOP_DIR/plans/failed"
mkdir -p "$LOOP_DIR/plans/blocked"
mkdir -p "$LOOP_DIR/history"

# Initialize state.json
if [ ! -f "$LOOP_DIR/plans/state.json" ]; then
    echo '{"plans": {}}' > "$LOOP_DIR/plans/state.json"
    echo "Created: plans/state.json"
fi

# Initialize progress file
if [ ! -f "$LOOP_DIR/claude-progress.txt" ]; then
    cat > "$LOOP_DIR/claude-progress.txt" << EOF
# Agent Loop Progress Log
# Created: $(date -Iseconds)
# Project: $PWD

EOF
    echo "Created: claude-progress.txt"
fi

# Initialize log file
if [ ! -f "$LOOP_DIR/claude-loop.log" ]; then
    touch "$LOOP_DIR/claude-loop.log"
    echo "Created: claude-loop.log"
fi

# Add to .gitignore if not already present
if [ -f "$PWD/.gitignore" ]; then
    if ! grep -q "^\.claude-loop/$" "$PWD/.gitignore" && ! grep -q "^\.claude-loop$" "$PWD/.gitignore"; then
        echo "" >> "$PWD/.gitignore"
        echo "# Claude Loop runtime data" >> "$PWD/.gitignore"
        echo ".claude-loop/" >> "$PWD/.gitignore"
        echo "Added .claude-loop/ to .gitignore"
    else
        echo ".claude-loop/ already in .gitignore"
    fi
else
    cat > "$PWD/.gitignore" << EOF
# Claude Loop runtime data
.claude-loop/
EOF
    echo "Created .gitignore with .claude-loop/"
fi

echo ""
echo "Claude Loop initialized successfully!"
echo ""
echo "Directory structure:"
echo "  .claude-loop/"
echo "  ├── plans/"
echo "  │   ├── ready/      # Plans queued for execution"
echo "  │   ├── in-progress/ # Currently executing plan"
echo "  │   ├── completed/   # Successfully finished plans"
echo "  │   ├── failed/      # Plans that need recovery"
echo "  │   ├── blocked/     # Plans waiting on external factors"
echo "  │   └── state.json   # Plan metadata"
echo "  ├── history/         # Archived conversations"
echo "  ├── claude-progress.txt  # Human-readable session summaries"
echo "  └── claude-loop.log      # Iteration logs"
echo ""
echo "Next steps:"
echo "  1. Start the loop: nohup claude-loop.sh > .claude-loop/claude-loop.out 2>&1 &"
echo "  2. Check status: status.sh"
echo "  3. View conversation: view-conversation.sh 50"
