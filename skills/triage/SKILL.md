---
name: triage
description: Walk pending todo files in todos/ in priority order, presenting each finding and asking the user to approve / reject / defer. Updates both the `status:` frontmatter and the filename so state is visible from `ls`. Companion to /resolve-todo (which implements approved items).
argument-hint: "[p1|p2|p3 | <issue_id> | --deferred]"
allowed-tools: Read, Edit, Bash, AskUserQuestion
---

# Triage Pending Todos

Walk `todos/*-pending-*.md` (or, with arguments, a filtered subset), display each finding, and let the user mark it approved / rejected / deferred. State lives in two places that must stay in sync:

1. **Frontmatter:** `status:` field changes from `pending` → `approved` / `rejected` / `deferred`.
2. **Filename:** `NNN-pending-pX-slug.md` is renamed to `NNN-<status>-pX-slug.md`.

Both must be updated together.

## Step 1: Resolve scope from arguments

Parse `$ARGUMENTS`:

- **Empty** → walk all `todos/*-pending-*.md` sorted by priority then issue_id.
- **`p1` / `p2` / `p3`** → only that priority bucket.
- **A 3-digit issue_id (`042` or `42`)** → triage exactly that one todo, regardless of current status (re-triage allowed).
- **`--deferred`** → walk `todos/*-deferred-*.md` instead of pending (lets the user revisit deferred items).
- **Anything else** → print the valid forms and stop.

If `todos/` does not exist or no matching files are found, tell the user "Nothing to triage." and stop.

## Step 2: Sort the queue

Within the matched set, sort by priority (p1 first, then p2, then p3) and ascending issue_id. Build a list of file paths.

Print a one-line header: `Triaging N todo(s): <p1 count> p1, <p2 count> p2, <p3 count> p3.`

## Step 3: Walk the queue

For each file in order:

1. **Read** the file (Read tool).
2. **Display** to the user in this format:
   ```
   ─────────────────────────────────────────
   [N/M] {NNN} {priority} — {title}
   {file path}

   Problem: {problem section content, one paragraph}
   Location: {location field}
   Suggestion: {suggestion section content, trimmed}
   Tags: {tag list}
   Dependencies: {if any, otherwise omit this line}
   ─────────────────────────────────────────
   ```
3. **Ask** via AskUserQuestion with 4 options:
   - **Approve** — mark approved, ready for /resolve-todo to implement
   - **Reject** — won't fix; keep the record but don't surface again
   - **Defer** — revisit later (excluded from default /triage scan)
   - **Skip** — no state change, just go to the next one
   The user can type their own answer via "Other" — recognize `quit`/`stop`/`q` to end the session, and `edit` to open the file path (instruct them to edit in their editor, then re-display the same file when they're back).
4. **Apply** the decision:
   - **Approve / Reject / Defer:** update the frontmatter `status:` field via Edit (replace `status: pending` with `status: approved` / `rejected` / `deferred`), then rename the file via Bash:
     ```
     mv "todos/{NNN}-pending-{pX}-{slug}.md" "todos/{NNN}-{new_status}-{pX}-{slug}.md"
     ```
   - **Skip:** no changes.
   - **Quit:** stop the walk immediately; jump to Step 4.
5. **Advance** to the next file.

When re-triaging an item that's already in a non-pending state (the `--deferred` flow or an explicit issue_id), the Edit replaces the current status string (e.g. `status: deferred`) and the `mv` renames from the current state suffix.

## Step 4: Print the session summary

After the walk completes (or the user quits), print a summary:

```
## Triage Complete

| Action   | Count |
|----------|-------|
| Approved | X     |
| Rejected | Y     |
| Deferred | Z     |
| Skipped  | W     |

Approved items ready for /resolve-todo:
- 001 — {title}
- 005 — {title}

Next step: `/resolve-todo` to implement the highest-priority approved item, or `/resolve-todo <NNN>` for a specific one.
```

Skip empty sections. If nothing was approved, omit the "ready for /resolve-todo" section.

## Notes for the model running this skill

- Use AskUserQuestion **one finding at a time** — never batch decisions into a single question. The user wants to read each finding before deciding.
- When displaying the **Problem** and **Suggestion** sections, render them as-is (markdown is fine), but trim trailing whitespace and don't add headers the source file didn't have.
- The skill is **non-destructive**: it never edits the body content of the todo, never deletes files. Only the `status:` line and the filename change.
- If the Edit step fails (e.g. the file's `status:` line is malformed), report which file and stop — do not rename a file whose frontmatter you couldn't update, or the two will go out of sync.
- Display the issue_id as it appears in the filename prefix (with leading zeros), e.g. `001`, `042`.
- Do not run any other tooling (tests, builds, git) — this skill is purely the triage decision step.
