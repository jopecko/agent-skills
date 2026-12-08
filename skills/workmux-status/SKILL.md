---
name: workmux-status
description: workmux in a bare-repo layout where wt owns worktrees. Use when opening or closing a task's tmux window, or reading agent status with workmux.
---

`wt` creates and removes every worktree. workmux owns only the tmux windows and the agent status.

| Task | Command |
|---|---|
| Open or switch to a task's window | `workmux open <branch>` |
| Start a task with a prompt in its own window | `workmux open <branch> -p "<prompt>"`, after `wt switch --create <branch> --base origin/main` |
| Close a task's window | `workmux close <branch>`, run before `wt remove` |
| See worktrees, windows and agent status | `workmux list` |

Worktrees come from `wt switch --create` and leave through `wt remove`, which detects squash merges. Merges happen on GitHub. So `workmux add`, `workmux merge` and `workmux remove` stay unused here.

Run `workmux close` from outside the task window: run inside it, it closes the window that runs the command. After `wt remove`, `workmux close` cannot find the worktree, so close first.

The hooks in `hooks/hooks.json` report status from each Claude session to the tmux pane it runs in. They come from the `workmux-status` plugin in raine/workmux. After a workmux upgrade, compare them with upstream `.claude-plugin/plugin.json`.
