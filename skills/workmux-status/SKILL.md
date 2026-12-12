---
name: workmux-status
description: workmux in a bare-repo layout where wt owns worktrees. Use when opening or closing a task's tmux window, cleaning up merged worktrees, reading agent status with workmux, using the workmux dashboard, or reviewing a PR in its own window (wpr).
---

`wt` creates and removes every worktree. workmux owns only the tmux windows and the agent status.

| Task | Command |
|---|---|
| Open or switch to a task's window | `workmux open <branch>` |
| Start a task with a prompt in its own window | `workmux open <branch> -p "<prompt>"`, after `wt switch --create <branch> --base origin/main` |
| Close a task's window | `workmux close <branch>`, run before `wt remove` |
| See worktrees, windows and agent status | `workmux list` |

Worktrees come from `wt switch --create` and leave through `wt remove`. Merges happen on GitHub. So `workmux add`, `workmux merge` and `workmux remove` stay unused here.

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

## Reviewing a PR

The user's shell function `wpr <pr-number> [prompt...]` gives an open PR its own worktree and window, with a read-only review (or the prompt) running in it. The default prompt runs `/code-review <pr-number>` and tells the agent to draft comments only: no edits, no commits, no offer to apply fixes. It is a shell function, so it is not available in a non-interactive Bash call. The same steps as commands:

```sh
path=$(command wt switch "pr:<pr-number>" --format json | jq -r '.path // empty')
workmux open "$(basename "$path")" -p "Review PR <pr-number>. A teammate wrote it, so this session is read-only: do not edit files, commit, push, or offer to apply fixes. Run /code-review <pr-number>, verify each finding, then draft inline comments for me to approve. Do not post them."
```

- The worktree folder names the window, because a fork PR's local branch can differ from its head branch.
- Each PR worktree is a new folder, so Claude asks once if the user trusts it. Workmux shows 🤖 while that question is open. Trusting the folder is the user's decision: tell them to answer it in the window.
- Trust lets the checkout's own `.claude/` settings and hooks run. For a PR from outside the user's team, run `/code-review <pr-number>` in `main/`, which reads the PR through `gh`.
- `wpr` works only on open PRs. A merged PR's branch is usually gone from GitHub.

To clean up, run `workmux close <worktree-folder>`, then `wt remove -D <branch>`. Without `-D`, `wt remove` keeps the local branch of a PR that is not merged.

## Closing

Run `workmux close` from outside the task window: run inside it, it closes the window that runs the command. After `wt remove`, `workmux close` cannot find the worktree, so close first.

## Cleaning up merged worktrees

1. Get every PR state in one call, any author: `gh pr list --state all --limit 300 --json headRefName,number,state,author`. Match each worktree branch from `workmux list` to its PR.
2. Remove a worktree only when its PR is merged or closed, `git -C <path> status --porcelain` is empty, and `workmux list` shows no working agent. List the rest with the reason you kept each one: an open PR, no PR, uncommitted changes, or unpushed commits. Ask before you remove any of them.
3. For a row with a window (MUX ✓), run `workmux close <worktree-folder>` first.
4. Remove them all in one call: `wt remove --foreground <branch>...`.
5. `wt remove` keeps a branch when main does not hold the same content. A squash-merged branch can look unmerged when main later changed the same files. When the branch's PR is merged, delete it with `git branch -D <branch>`. GitHub keeps the PR head ref.

## Status hooks

The hooks in `hooks/hooks.json` report status from each Claude session to the tmux pane it runs in. They come from the `workmux-status` plugin in raine/workmux. After a workmux upgrade, compare them with upstream `.claude-plugin/plugin.json`.
