#!/bin/bash
set -euo pipefail

# Ralph Loop - repeatedly run Claude Code until completion promise or max iterations

# Defaults
max_iterations=10
verbose=false
skip_permissions=false
sleep_seconds=0
prompt=""
prompt_file=""

usage() {
    cat <<EOF
Usage: $0 [OPTIONS] [PROMPT]

Run Claude Code in a loop until <promise>DONE</promise> is found or max iterations reached.

Options:
    --prompt-file FILE    Read prompt from file instead of inline argument
    --max-iterations N    Maximum iterations (default: 10)
    --skip-permissions    Pass --dangerously-skip-permissions to Claude Code
    --sleep SECONDS       Sleep for SECONDS between iterations (default: 0)
    --verbose             Show timestamps and save iteration outputs to logs
    -h, --help            Show this help message

Examples:
    $0 "Fix all TypeScript errors and ensure tests pass"
    $0 --prompt-file task.md --max-iterations 25 --skip-permissions --verbose
EOF
    exit 0
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --prompt-file)
            prompt_file="$2"
            shift 2
            ;;
        --max-iterations)
            max_iterations="$2"
            shift 2
            ;;
        --skip-permissions)
            skip_permissions=true
            shift
            ;;
        --sleep)
            sleep_seconds="$2"
            shift 2
            ;;
        --verbose)
            verbose=true
            shift
            ;;
        -h|--help)
            usage
            ;;
        -*)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
        *)
            prompt="$1"
            shift
            ;;
    esac
done

# Resolve prompt from file if specified
if [[ -n "$prompt_file" ]]; then
    if [[ ! -f "$prompt_file" ]]; then
        echo "Error: Prompt file not found: $prompt_file" >&2
        exit 1
    fi
    prompt=$(cat "$prompt_file")
fi

# Validate we have a prompt
if [[ -z "$prompt" ]]; then
    echo "Error: No prompt provided (use inline arg or --prompt-file)" >&2
    echo "Run '$0 --help' for usage information" >&2
    exit 1
fi

# Setup verbose logging directory
log_dir=""
if $verbose; then
    log_dir="ralph_logs/$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$log_dir"
    echo "Verbose mode: logs will be saved to $log_dir/"
fi

# Build base claude command
claude_cmd=(claude -p "$prompt" --print --permission-mode=acceptEdits)
if $skip_permissions; then
    claude_cmd+=(" --dangerously-skip-permissions")
fi

# Main loop
iteration=0
while [ $iteration -lt $max_iterations ]; do
    iteration=$((iteration + 1))

    echo "=== Ralph iteration $iteration/$max_iterations ==="

    if $verbose; then
        echo "[$(date '+%H:%M:%S')] Starting iteration $iteration"
    fi

    # Run claude and capture output
    set +e
    output=$("${claude_cmd[@]}" 2>&1)
    exit_code=$?
    set -e

    # Display output
    echo "$output"

    if $verbose; then
        echo "[$(date '+%H:%M:%S')] Claude exited with code: $exit_code"
        echo "$output" > "$log_dir/iteration_$iteration.txt"
    fi

    # Check for completion promise
    if echo "$output" | grep -q "<promise>DONE</promise>"; then
        echo ""
        echo "=== Completion promise found on iteration $iteration ==="
        if $verbose; then
            echo "Logs saved to: $log_dir/"
        fi
        exit 0
    fi

    # Sleep between iterations if specified
    if [[ $sleep_seconds -gt 0 ]]; then
        if $verbose; then
            echo "[$(date '+%H:%M:%S')] Sleeping for $sleep_seconds seconds..."
        fi
        sleep "$sleep_seconds"
    fi
done

echo ""
echo "=== Max iterations ($max_iterations) reached without completion ==="
if $verbose; then
    echo "Logs saved to: $log_dir/"
fi
exit 1
