# Ralph

A bash loop that runs [Claude Code](https://github.com/anthropics/claude-code) repeatedly until a task is complete.

Named after the [Ralph Wiggum Method](https://www.aihero.dev/tips-for-ai-coding-with-ralph-wiggum) - a technique that forces an AI agent to iteratively fix its own errors until success.

## How It Works

1. Runs Claude Code with your prompt
2. Checks if the output contains `<promise>DONE</promise>`
3. If found, exits successfully
4. If not, loops and tries again
5. Stops at max iterations to prevent runaway costs

## Usage

```bash
# Inline prompt
./ralph.sh "Fix all TypeScript errors. Output <promise>DONE</promise> when tests pass."

# Prompt from file
./ralph.sh --prompt-file task.md

# With options
./ralph.sh --prompt-file task.md --max-iterations 25 --skip-permissions --verbose
```

## Options

| Flag | Default | Description |
|------|---------|-------------|
| `--prompt-file FILE` | - | Read prompt from file instead of inline |
| `--max-iterations N` | 10 | Maximum loop iterations |
| `--skip-permissions` | false | Pass `--dangerously-skip-permissions` to Claude |
| `--verbose` | false | Log timestamps and save each iteration's output |
| `-h, --help` | - | Show help message |

## Writing Prompts

Your prompt should instruct Claude to output `<promise>DONE</promise>` only when the task is truly complete. Example:

```
Fix all failing tests in this project.

Run `npm test` after each change. Only output <promise>DONE</promise> when all tests pass.
```

## Exit Codes

- `0` - Completion promise found (success)
- `1` - Max iterations reached without completion

## Verbose Mode

When `--verbose` is enabled, logs are saved to `ralph_logs/<timestamp>/`:

```
ralph_logs/
  20250115_143022/
    iteration_1.txt
    iteration_2.txt
    ...
```

## Safety

- Always set a reasonable `--max-iterations` to control costs
- Use `--skip-permissions` only in sandboxed environments
- Consider running in Docker for isolation when using skip-permissions
