---
name: workmux-status
description: workmux in a bare-repo layout where wt owns worktrees. Use when opening or closing a task's tmux window, reading agent status with workmux, or using the workmux dashboard.
---

`wt` creates and removes every worktree. workmux owns only the tmux windows and the agent status.

| Task | Command |
|---|---|
| Open or switch to a task's window | `workmux open <branch>` |
| Start a task with a prompt in its own window | `workmux open <branch> -p "<prompt>"`, after `wt switch --create <branch> --base origin/main` |
| Close a task's window | `workmux close <branch>`, run before `wt remove` |
| See worktrees, windows and agent status | `workmux list` |

Worktrees come from `wt switch --create` and leave through `wt remove`, which detects squash merges. Merges happen on GitHub. So `workmux add`, `workmux merge` and `workmux remove` stay unused here.

## Dashboard

`prefix` + `C-s` opens `workmux dashboard` in a tmux popup. `prefix` + `C-t` shows or hides the sidebar, where a row's timer is the time since its last status change.

| Key | Action |
|---|---|
| `j` / `k` | Move down / up |
| `Enter` | Go to the agent's window |
| `p` | Peek at the agent's pane |
| `/` | Filter the rows. `Esc` clears the filter. |
| `?` | Show all keys |
| `q` | Close the dashboard |

The dashboard also has `m` (local merge), `r` (remove the worktree and its branch), `R` (remove merged or gone worktrees in bulk) and `X` (kill the agent). Use GitHub for merges and `wt remove` for worktrees, so `m`, `r` and `R` stay unused. `X` stops the agent at once, so use it only on the user's request.

## Closing

Run `workmux close` from outside the task window: run inside it, it closes the window that runs the command. After `wt remove`, `workmux close` cannot find the worktree, so close first.

## Status hooks

The hooks in `hooks/hooks.json` report status from each Claude session to the tmux pane it runs in. They come from the `workmux-status` plugin in raine/workmux. After a workmux upgrade, compare them with upstream `.claude-plugin/plugin.json`.
