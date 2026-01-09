#!/bin/bash

# Claude Autonomous Loop System
# Runs Claude Code in a loop, with each iteration having a focused task
# Works in any project directory with any project management system

set -e

# Configuration
MAX_ITERATIONS=${MAX_ITERATIONS:-20}

# Detect plugin directory (where this script lives)
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Runtime data in current project
LOOP_DIR="$PWD/.claude-loop"
PLANS_DIR="$LOOP_DIR/plans"
READY_DIR="$PLANS_DIR/ready"
IN_PROGRESS_DIR="$PLANS_DIR/in-progress"
COMPLETED_DIR="$PLANS_DIR/completed"
FAILED_DIR="$PLANS_DIR/failed"
BLOCKED_DIR="$PLANS_DIR/blocked"
STATE_FILE="$PLANS_DIR/state.json"
PROGRESS_FILE="$LOOP_DIR/claude-progress.txt"
LOG_FILE="$LOOP_DIR/claude-loop.log"

# Allowed tools for Claude - generic tools that work anywhere
ALLOWED_TOOLS="Bash,Read,Write,Edit,Glob,Grep,Task,WebFetch,mcp__circleci__*,mcp__chrome-devtools__*,mcp__linear__*"

usage() {
    cat <<'EOF'
Usage: claude-loop.sh [options]

Options:
  --max-iterations <n>  Max loop iterations (default: 20, env: MAX_ITERATIONS)
  --help, -h            Show this help

The loop will run in the current directory. Make sure to run init-loop.sh first.
EOF
}

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        --max-iterations)
            MAX_ITERATIONS="$2"
            shift 2
            ;;
        --max-iterations=*)
            MAX_ITERATIONS="${1#*=}"
            shift
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "Unknown argument: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

# Check if loop directory is initialized
if [ ! -d "$LOOP_DIR" ]; then
    echo "Error: Loop not initialized. Run init-loop.sh first." >&2
    exit 1
fi

# Ensure directories exist
mkdir -p "$READY_DIR" "$IN_PROGRESS_DIR" "$COMPLETED_DIR" "$FAILED_DIR" "$BLOCKED_DIR"

# Initialize state.json if it doesn't exist
if [ ! -f "$STATE_FILE" ]; then
    echo '{"plans": {}}' > "$STATE_FILE"
fi

# Initialize progress file if it doesn't exist
if [ ! -f "$PROGRESS_FILE" ]; then
    echo "# Agent Loop Progress Log" > "$PROGRESS_FILE"
    echo "# Created: $(date -Iseconds)" >> "$PROGRESS_FILE"
    echo "" >> "$PROGRESS_FILE"
fi

# Helper functions to check for plans (deterministic - no AI needed)
get_failed_plan() {
    # Get oldest failed plan (retry oldest failures first)
    ls -t "$FAILED_DIR"/*.md 2>/dev/null | tail -1
}

get_ready_plan() {
    # Get oldest ready plan (FIFO order)
    ls -t "$READY_DIR"/*.md 2>/dev/null | tail -1
}

get_in_progress_plan() {
    # Get any in-progress plan (there should only be one)
    ls "$IN_PROGRESS_DIR"/*.md 2>/dev/null | head -1
}

AGENT_EXIT_CODE=0
run_agent() {
    local prompt="$1"

    # Add autonomous loop context to the prompt
    local full_prompt="AUTONOMOUS LOOP MODE: You are running in a non-interactive automated loop. You MUST NOT ask for user input or wait for decisions. Make all decisions autonomously based on best practices:

- If git is dirty with untracked files (.claude/, history/), add them to .gitignore and continue
- If pre-commit modifies files, stage them and retry the commit automatically
- If you need permissions (like MCP tools), proceed without them or skip that step
- If there are issues, fix them yourself or document and move to failed state
- NEVER output messages asking the user what to do

Your task: $prompt"

    claude -p --allowedTools "$ALLOWED_TOOLS" -- "$full_prompt" 2>&1 | tee -a "$LOG_FILE"

    AGENT_EXIT_CODE=${PIPESTATUS[0]}
}

# Main loop
iteration=0
consecutive_failures=0
MAX_CONSECUTIVE_FAILURES=3

log "=== Starting Agent Loop ==="
log "Max iterations: $MAX_ITERATIONS"
log "Plans directory: $PLANS_DIR"
log "Plugin directory: $PLUGIN_DIR"

while [ $iteration -lt $MAX_ITERATIONS ]; do
    iteration=$((iteration + 1))
    log "=== Starting iteration $iteration of $MAX_ITERATIONS ==="

    # Determine mode based on plan state (priority order)
    mode=""
    plan_file=""

    # Priority 1: Failed plans need recovery
    failed_plan=$(get_failed_plan)
    if [ -n "$failed_plan" ]; then
        log "Found failed plan needing recovery: $failed_plan"
        plan_file="$failed_plan"
        mode="recover"
    fi

    # Priority 2: In-progress plans need to be driven forward
    if [ -z "$mode" ]; then
        in_progress_plan=$(get_in_progress_plan)
        if [ -n "$in_progress_plan" ]; then
            log "Found in-progress plan: $in_progress_plan"
            plan_file="$in_progress_plan"
            mode="drive-forward"
        fi
    fi

    # Priority 3: Ready plans should be executed
    if [ -z "$mode" ]; then
        ready_plan=$(get_ready_plan)
        if [ -n "$ready_plan" ]; then
            log "Found ready plan: $ready_plan"
            # Move to in-progress (atomic lock)
            plan_filename=$(basename "$ready_plan")
            mv "$ready_plan" "$IN_PROGRESS_DIR/$plan_filename"
            plan_file="$IN_PROGRESS_DIR/$plan_filename"
            mode="execute"
        fi
    fi

    # Priority 4: No plans, find new work
    if [ -z "$mode" ]; then
        log "No existing plans. Will search for new work."
        mode="plan"
    fi

    # Run agent with appropriate command
    log "Mode: $mode"

    case "$mode" in
        "recover")
            log "Recovering failed plan: $plan_file"
            run_agent "Use skill file $PLUGIN_DIR/skills/recover-failed/SKILL.md and follow it. Input plan file: $plan_file"
            exit_code=$AGENT_EXIT_CODE
            ;;

        "drive-forward")
            log "Driving forward in-progress plan: $plan_file"
            run_agent "Use skill file $PLUGIN_DIR/skills/drive-forward/SKILL.md and follow it. Input plan file: $plan_file"
            exit_code=$AGENT_EXIT_CODE
            ;;

        "execute")
            log "Executing ready plan: $plan_file"
            run_agent "Use skill file $PLUGIN_DIR/skills/execute-plan/SKILL.md and follow it. Input plan file: $plan_file"
            exit_code=$AGENT_EXIT_CODE

            if [ $exit_code -eq 0 ]; then
                log "Plan executed successfully"
                # Move to completed (skill should do this, but fallback)
                if [ -f "$plan_file" ]; then
                    mv "$plan_file" "$COMPLETED_DIR/"
                fi
            else
                log "Plan execution failed with exit code $exit_code"
                # Move to failed for recovery
                if [ -f "$plan_file" ]; then
                    mv "$plan_file" "$FAILED_DIR/"
                fi
            fi
            ;;

        "plan")
            log "Searching for work and creating plan..."
            run_agent "Use skill file $PLUGIN_DIR/skills/find-work/SKILL.md and follow it."
            exit_code=$AGENT_EXIT_CODE
            ;;
    esac

    # Track consecutive failures for circuit breaker
    if [ $exit_code -ne 0 ]; then
        consecutive_failures=$((consecutive_failures + 1))
        log "Failure count: $consecutive_failures"

        if [ $consecutive_failures -ge $MAX_CONSECUTIVE_FAILURES ]; then
            log "ERROR: $MAX_CONSECUTIVE_FAILURES consecutive failures. Stopping to prevent runaway."
            log "Check the logs and plans/failed/ directory for issues."
            exit 1
        fi

        # Exponential backoff on failure
        sleep_time=$((10 * consecutive_failures))
        log "Backing off for ${sleep_time}s before next iteration..."
        sleep $sleep_time
    else
        consecutive_failures=0  # Reset on success
    fi

    # Brief pause between iterations
    log "Iteration $iteration complete. Pausing before next iteration..."
    sleep 5
done

log "=== Reached maximum iterations ($MAX_ITERATIONS). Exiting. ==="

# Print summary
echo ""
echo "=== Loop Summary ==="
echo "Ready:       $(ls "$READY_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "In Progress: $(ls "$IN_PROGRESS_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Completed:   $(ls "$COMPLETED_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Failed:      $(ls "$FAILED_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "Blocked:     $(ls "$BLOCKED_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')"
