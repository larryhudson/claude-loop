#!/bin/bash

# Status script for Claude Loop
# Shows the current state of the loop in the current project

LOOP_DIR="$PWD/.claude-loop"
PLANS_DIR="$LOOP_DIR/plans"

if [ ! -d "$LOOP_DIR" ]; then
    echo "Error: Loop not initialized in this directory."
    echo "Run init-loop.sh to initialize."
    exit 1
fi

echo "=== Claude Loop Status ==="
echo "Directory: $LOOP_DIR"
echo ""

# Check if loop is running
if [ -f "$LOOP_DIR/claude-loop.pid" ]; then
    pid=$(cat "$LOOP_DIR/claude-loop.pid")
    if kill -0 "$pid" 2>/dev/null; then
        echo "Status: RUNNING (PID: $pid)"
    else
        echo "Status: NOT RUNNING (stale PID file)"
    fi
else
    echo "Status: NOT RUNNING"
fi
echo ""

echo "=== Plan Status ==="
echo "Ready:       $(ls "$PLANS_DIR/ready"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "In Progress: $(ls "$PLANS_DIR/in-progress"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Completed:   $(ls "$PLANS_DIR/completed"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Failed:      $(ls "$PLANS_DIR/failed"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Blocked:     $(ls "$PLANS_DIR/blocked"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo ""

# Show current plan if any
in_progress=$(ls "$PLANS_DIR/in-progress"/*.md 2>/dev/null | head -1)
if [ -n "$in_progress" ]; then
    echo "=== Current Plan ==="
    echo "File: $(basename "$in_progress")"
    # Show first few lines (title and ticket info)
    head -10 "$in_progress" | grep -E "^#|^\*\*" | head -5
    echo ""
fi

# Show recent log entries
if [ -f "$LOOP_DIR/claude-loop.log" ]; then
    echo "=== Recent Activity ==="
    tail -20 "$LOOP_DIR/claude-loop.log"
fi
