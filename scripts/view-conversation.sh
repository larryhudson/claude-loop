#!/bin/bash
# View the most recent loop conversation (excluding current session)
# Usage: view-conversation.sh [lines]

LINES=${1:-50}

# Detect plugin directory for the Python script
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CCVIEW="$PLUGIN_DIR/scripts/view_claude_code_conversation_jsonl.py"

# Dynamically determine the Claude project directory from PWD
# Claude stores projects in ~/.claude/projects/ with path-based names
PROJECT_PATH=$(echo "$PWD" | sed 's|/|-|g' | sed 's|^-||')
PROJECT_DIR=~/.claude/projects/"$PROJECT_PATH"

if [ ! -f "$CCVIEW" ]; then
    echo "Error: view_claude_code_conversation_jsonl.py not found at $CCVIEW"
    exit 1
fi

if [ ! -d "$PROJECT_DIR" ]; then
    echo "Error: Project directory not found: $PROJECT_DIR"
    echo ""
    echo "Available projects:"
    ls ~/.claude/projects/ 2>/dev/null | head -10
    exit 1
fi

# Get all main session files (UUID pattern, not agent-*)
# Sort by modification time, newest first
sessions=()
for f in $(ls -t "$PROJECT_DIR"/*.jsonl 2>/dev/null); do
    bn=$(basename "$f")
    case "$bn" in
        agent-*) continue ;;  # Skip agent subprocess files
        *) sessions+=("$f") ;;
    esac
done

if [ ${#sessions[@]} -lt 2 ]; then
    echo "Not enough sessions found. Need at least 2 (current + loop)."
    echo "Found: ${#sessions[@]}"
    if [ ${#sessions[@]} -eq 1 ]; then
        echo ""
        echo "Only one session found. Showing it:"
        python3 "$CCVIEW" "${sessions[0]}" | tail -"$LINES"
    fi
    exit 1
fi

# First session is current (most recently modified)
current="${sessions[0]}"
# Second session is likely the loop
loop_session="${sessions[1]}"

echo "=== Loop Conversation Monitor ==="
echo "Current session (excluded): $(basename "$current")"
echo "Loop session: $(basename "$loop_session")"
echo "Last modified: $(stat -f '%Sm' "$loop_session" 2>/dev/null || stat -c '%y' "$loop_session" 2>/dev/null)"
echo "Showing last $LINES lines"
echo "=================================="
echo ""

python3 "$CCVIEW" "$loop_session" | tail -"$LINES"
