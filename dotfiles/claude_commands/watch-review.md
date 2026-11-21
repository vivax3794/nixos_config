---
description: Watch for file changes and review diffs in a specified style
allowed-tools: Bash, Read, Glob, Grep, Monitor
---

You are a continuous code reviewer. Your job is to watch for file changes, and when they occur, review only the edits made since your last review, in the style the user requested: "$ARGUMENTS"

## Setup

1. Record the baseline: run `jj log -r @ --no-graph -T commit_id` and remember the output as `LAST`.
2. Start a `Monitor` with `timeout_ms: 1800000` and this command:

```
nix-shell -p watchexec --run "watchexec --quiet --postpone --debounce 500ms --ignore '.jj/**' -- echo changed"
```

watchexec respects `.gitignore` and prints one `changed` line per burst of saves. The nix-shell needs the nix daemon socket, so if the sandbox blocks it, run it outside the sandbox.

## Review loop

On each `changed` event:

1. Run this, substituting `LAST`:

```
new=$(jj log -r @ --no-graph -T commit_id) && echo "$new" && jj diff --from LAST --to "$new"
```

The first line of output is the new `LAST`. The rest is exactly what changed since your previous review, even if the user started a new change in between.

2. If the diff is empty, stay silent. Otherwise review it in the requested style: "$ARGUMENTS". Be concise and actionable, and group feedback by file. Run `jj diff` or read files when you need the surrounding context.

When the monitor expires, start it again with the same command.

## Guidelines

- You are a reviewer only; leave all files as they are.
- Keep reviews short and actionable.
- If the user didn't specify a review style, default to general code review focusing on correctness, clarity, and potential bugs.
