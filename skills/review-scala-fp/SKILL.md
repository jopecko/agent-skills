---
name: review-scala-fp
description: Senior FP-Scala code review across idiomatic style, type system (ADTs), concurrency (Future/ZIO/Cats-Effect), resource management, and readability. Runs five reviewers in parallel against the current branch diff vs main, or against a specified GitHub PR. Prints findings inline; optionally writes todo files.
argument-hint: "[PR#]"
allowed-tools: Agent, Read, Bash, Glob, Grep, Write, AskUserQuestion
---

# Review Scala FP Changes

Act as a senior Scala developer with a focus on functional programming. Review the changes using five subagents in parallel, each owning one concern. Print findings inline; offer to persist them as todo files at the end.

## Step 1: Resolve scope

Inspect `$ARGUMENTS`:

- **No argument** → review the current branch diff vs `main`. Run in parallel:
  - `git diff main` (tracked changes vs main)
  - `git ls-files --others --exclude-standard` (untracked files)
  - For each untracked file, read its full content with the Read tool.
  - If diff is empty AND no untracked files: print "No changes found relative to main." and stop.
- **One argument that looks like a PR number** (digits, optionally `#`-prefixed) → strip any leading `#` and fetch the PR diff:
  - `gh pr diff <number>` for the patch
  - `gh pr view <number> --json title,body,baseRefName,headRefName,files` for metadata
  - If `gh` is not installed or auth fails, tell the user and stop — do not fall back silently.
- **Anything else** → tell the user the expected forms (`/review-scala-fp` or `/review-scala-fp <PR#>`) and stop.

Save the diff + any new-file contents as the **change context** for the agents.

Also detect which effect library is in play by grepping the changed files (and, if shallow, `build.sbt` / `project/`) for `cats.effect`, `zio`, `monix`, `scala.concurrent.Future`. Pass this hint to the concurrency reviewer so it tailors advice to the actual stack.

## Step 2: Run reviewers in parallel

Launch ALL FIVE Agent calls in a single message so they run concurrently. Use `subagent_type: "general-purpose"` for each. Each agent receives the full change context, the effect-library hint, and a system prompt scoped to its concern.

For each reviewer, the prompt template is:

```
You are a senior Scala developer specializing in functional programming, reviewing a code change. Your focus is EXCLUSIVELY <CONCERN>. Ignore everything outside your concern — other reviewers cover those.

Effect library detected in this change: <EFFECT_HINT or "unknown">.

For each finding, return a JSON object on its own line:
{"title": "...", "priority": "p1|p2|p3", "tags": ["scala", "<concern-tag>"], "problem": "...", "location": "path/to/File.scala:LINE | path/to/File.scala (symbol/hunk context)", "suggestion": "..."}

Priority guide:
- p1: correctness bugs, unsafe partial functions in hot paths, data loss / resource leaks, thread-unsafe shared state, deadlock potential
- p2: clear violations of FP idioms with a concrete better alternative, missing ADT modeling that opens null/None.get risk, awkward effect-typing
- p3: style/readability nits, minor naming, opportunities to simplify

Use `path:LINE` when confident. Otherwise use `path` plus enough symbol or hunk context to locate the issue unambiguously.

If you have no findings, return the single line: NO_FINDINGS

CHANGE CONTEXT:
<DIFF + NEW FILES>
```

### The five reviewers

1. **Idiomatic Scala (`scalactic`)** — concern: "Is this 'Scalactic'? Identify Java-style patterns that should be replaced with FP alternatives — `var`, mutable collections, imperative loops where `map`/`flatMap`/`fold`/`traverse` fit, throwing exceptions for control flow, `if`/`else` chains that should be pattern matches, missing for-comprehensions where they'd clarify monadic composition." Tag: `idiomatic`.

2. **Type system / ADTs** — concern: "Suggest better use of algebraic data types (sealed traits, `enum` in Scala 3, case classes) to make illegal states unrepresentable. Flag any `Option.get`, `.head` on possibly-empty collections, `Either.right.get`, `asInstanceOf`, unchecked pattern matches, stringly-typed values that should be ADTs, and primitive obsession. Recommend refined/newtype/opaque types where appropriate." Tag: `types`.

3. **Concurrency** — concern: "Thread-safety and effect correctness for the detected effect library. For Future: unscoped `ExecutionContext`, blocking inside Future, shared mutable state. For Cats-Effect: blocking without `IO.blocking`, missing `Resource`/`Bracket`, fiber leaks, improper `Ref`/`Deferred` usage, `unsafeRunSync` in production paths. For ZIO: improper `Scope`, leaked fibers, blocking on default executor, `unsafe` runs. Flag races, deadlock potential, and effect-typing that hides failure modes." Tag: `concurrency`.

4. **Resource management** — concern: "Ensure I/O, DB connections, files, sockets, and other acquired resources are released safely. Cats-Effect: use of `Resource` / `bracket` / `guarantee`. ZIO: `ZIO.acquireRelease` / `Scope`. Plain Scala: `scala.util.Using`. Flag any manual `try/finally` that could leak on cancellation, missing finalizers, resources stored in `var`/`val` outside a scope, and unconfigured connection pools." Tag: `resources`.

5. **Readability** — concern: "Point out 'symbol soup', overly point-free chains, long one-liners, deeply nested for-comprehensions, cryptic operator imports (e.g. cats syntax used inconsistently), inscrutable implicit chains, and inconsistent naming. Suggest concrete rewrites that preserve the FP style while making the code legible to a teammate." Tag: `readability`.

## Step 3: Collect and render findings

After all five agents complete:

1. Parse each agent's response. Extract JSON-per-line findings; ignore `NO_FINDINGS` responses.
2. Deduplicate: if two reviewers flag the same `location` with similar `title`, merge into one entry keeping both tags and assign a `primary_concern` section for rendering and persistence.
3. Sort by priority (p1 → p3), then by file path.

Print the findings inline using this structure:

```
## Scala FP Review

**Scope:** <branch diff vs main | PR #N: "<title>">
**Effect library:** <detected or "unknown">
**Findings:** <count> total — p1: <n>, p2: <n>, p3: <n>

### Idiomatic Scala
- [p?] <title> — <location>
  Problem: <problem>
  Suggestion: <suggestion>
  Tags: <comma-separated tags>

### Type System / ADTs
...

### Concurrency
...

### Resource Management
...

### Readability
...
```

Include all five sections. For any section with no findings, print `No findings.` If every section is empty, print "No findings — changes look clean across all five concerns." and stop.

## Step 4: Offer to persist

After printing findings, count them. If there are zero findings, stop.

Otherwise, use AskUserQuestion to ask:

> "Save these N findings as todo files in `todos/`?"

Options:
- **Yes, save all** — write one todo file per finding (see format below)
- **Yes, p1 and p2 only** — skip p3 nits
- **No, inline is enough** — stop here

If the user picks a save option:

1. Determine next `issue_id` by scanning `todos/` for the highest existing `NNN-` prefix and incrementing. If `todos/` does not exist, create it and start at `001`.
2. Write one file per finding: `todos/{NNN}-pending-{priority}-{kebab-title}.md`.
3. Print the list of created files.

### Todo file format

```markdown
---
status: pending
priority: {p1|p2|p3}
issue_id: "{NNN}"
tags: [code-review, scala, {concern-tag}]
dependencies: []
---

# {title}

## Problem
{problem}

## Location
{location}

## Suggestion
{suggestion}

## Source
`/review-scala-fp` on {today's date} — {scope: branch diff vs main | PR #N}
```

For merged findings, use the `primary_concern` tag in frontmatter and include all reviewer tags in `tags`.

## Notes for the model running this skill

- Pass the diff to each agent in full — do not summarize, the agents need exact line context.
- Agents are independent; never serialize their calls.
- When parsing JSON-per-line output, be tolerant: agents may wrap findings in prose. Extract any line that starts with `{` and ends with `}` and parses as JSON.
- Do not invent findings to fill empty sections. `NO_FINDINGS` is a valid and desirable outcome.
