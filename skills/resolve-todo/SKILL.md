---
name: resolve-todo
description: Implement an approved todo from todos/. Reads the file, applies the suggested fix to the code, runs tests/typechecker, and marks the todo done on success. Companion to /triage.
argument-hint: "[<issue_id> | next]"
allowed-tools: Read, Edit, Write, Bash, Glob, Grep, AskUserQuestion
---

# Resolve an Approved Todo

Pick one approved todo, implement the fix described in its **Suggestion** section, validate the change, and mark the todo done.

## Step 1: Pick the target todo

Parse `$ARGUMENTS`:

- **`next` or empty** → pick the highest-priority approved todo (p1 first, then p2, then p3; ascending issue_id within a priority). Glob `todos/*-approved-*.md` and sort.
- **A 3-digit issue_id (`042` or `42`)** → pick `todos/{NNN}-approved-pX-*.md` exactly. If the file is found under a different status (e.g. `pending`, `deferred`), tell the user and stop — only approved items should be resolved.
- **Anything else** → print the valid forms and stop.

If no matching approved file exists, print "No approved todos to resolve." and stop.

## Step 2: Read and confirm

Read the chosen todo file. Display:

```
─────────────────────────────────────────
Resolving {NNN} {priority} — {title}
{file path}

Problem: {problem content}
Location: {location field}
Suggestion: {suggestion content}
Dependencies: {if any}
─────────────────────────────────────────
```

If `Dependencies:` lists any issue_ids, check those files. If any dependency is **not** in `done` status, warn the user — the suggestion might assume the dependency landed first. Ask via AskUserQuestion whether to proceed anyway, switch to the dependency, or stop.

Otherwise, ask via AskUserQuestion: "Proceed with the implementation?" with options:
- **Yes, implement** — proceed to Step 3
- **Show me the file(s) at the location first** — Read the file(s) at `Location:`, display the relevant lines, then re-ask
- **Cancel** — stop, no changes

## Step 3: Implement the suggestion

Carry out the **Suggestion** from the todo. Use the standard tools (Read / Edit / Write / Bash). Specifics depend on the todo, but follow these rules:

- **Stay narrowly scoped to the suggestion.** Don't refactor surrounding code, don't fix unrelated nits, don't bundle in other todos even if you notice they share a file. One todo, one fix.
- **Treat the Suggestion as the spec.** If the suggestion offers multiple options ("Preferred:" / "Minimum fix:" / "Or:"), pick the preferred one unless dependencies argue otherwise. If the suggestion is ambiguous about *which* option to take, ask via AskUserQuestion before editing.
- **Edit existing files**; only create new files if the suggestion explicitly calls for a new file (e.g. a shared constants module).
- **Match the codebase style.** Read enough surrounding context first that your edit fits in.

If during implementation you discover the suggestion is wrong or the code has already changed, **stop and tell the user** rather than ad-libbing a different fix. The triage decision was made against the original suggestion; a different fix needs a new decision.

## Step 4: Validate

Run the validation steps appropriate to what you changed:

- For Scala / Cats-Effect (this repo): a focused compile of the touched modules. From the repo root: `sbt "; <module>/compile ; <module>/Test/compile"`. If you don't know which module, run `sbt compile`.
- For test-only changes: also run the affected spec, e.g. `sbt "<module>/testOnly *WorkspaceOauthClientRoutesSpec*"`.
- For changes that touch route handlers or DSL signatures: compile **all** dependents, since signatures ripple.

Capture failures verbatim. If anything fails:

1. Show the user the failure.
2. Ask via AskUserQuestion whether to: try-to-fix (one more attempt), leave-as-is (keep edits but don't mark done), or revert (`git checkout -- <files>`).
3. If try-to-fix is chosen and a second attempt fails, **do not loop** — leave the change in place and ask the user to inspect.

Do NOT skip validation. A todo that "compiles in my head" but doesn't actually build hasn't been resolved.

## Step 5: Mark done

On successful validation:

1. Update the frontmatter `status:` field in the todo file from `approved` to `done` (Edit).
2. Rename the file via Bash: `mv todos/{NNN}-approved-{pX}-{slug}.md todos/{NNN}-done-{pX}-{slug}.md`.
3. Append a one-line "Resolved" note to the bottom of the file with today's date and a brief description of what was changed — this lets a future reader (or `/triage` re-run) see what closed the item.

Print a closing summary:

```
## Resolved {NNN} — {title}

Changed:
- {file_a}: {brief description}
- {file_b}: {brief description}

Validation: {what was run, and the result}

Remaining approved todos: {count}
Next: `/resolve-todo` for the next item, or `/triage` to keep triaging.
```

## Notes for the model running this skill

- This skill writes code. **Always** validate before marking done. A skipped validation step is a bug.
- If the user provides `<issue_id>` and the file is missing or in the wrong status, stop with a clear message — do not silently fall back to "next."
- Treat dependencies seriously: a todo whose dependency is still pending is usually not safe to resolve out of order.
- Never amend or commit. Leave the changes staged for the user; they'll choose when to commit.
- If a single todo's fix turns out to span more than ~3 files and substantial new code, pause and ask the user whether to split it into smaller todos first.
