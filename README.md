# agent-skills

Skills shared by Claude Code and Codex across machines.

- `skills/`: skills I wrote.
- `vendor/`: third-party skills, copied verbatim from upstream and pinned in `third-party.tsv` (name, GitHub repo, path, commit).

## New machine

```sh
git clone <remote> ~/.repos/agent-skills
~/.repos/agent-skills/bin/install
```

`bin/install` symlinks each skill into `~/.claude/skills/` (Claude Code) and `~/.agents/skills/` (Codex). It links skills one by one. Both dirs also hold skills from other sources: claude.ai sync (`~/.claude/skills/synced/`) and packages such as Homebrew `peon-ping`. It skips a dir that already exists. `--replace` moves it to `~/.local/state/agent-skills/backup/` first. Rerun after adding or removing a skill: it also prunes links to deleted ones. Pass other skill repos as arguments to link them too (`bin/install ~/.repos/agent-skills ~/.repos/agent-skills-work`). They need only a `skills/` dir.

## Third-party skills

```sh
bin/vendor add NAME OWNER/REPO PATH [REF]   # REF defaults to upstream HEAD
bin/vendor check                            # which skills changed upstream
bin/vendor update NAME [REF]                # re-copy, then review `git diff vendor/NAME` and commit
bin/vendor remove NAME                      # delete it, drop its row, unlink it from both agents
bin/vendor verify                           # which committed copies drift from their pinned commit
```

Adding:

1. Find the skill's folder (the one holding `SKILL.md`) in the upstream GitHub repo, e.g. `skills/productivity/writing-for-agents` in `mattpocock/skills`.
2. `bin/vendor add writing-for-agents mattpocock/skills skills/productivity/writing-for-agents`. NAME is the folder name it gets here and in the agents' skill dirs. Keep it equal to the `name:` in `SKILL.md`. `add` stops if NAME is already a skill in this repo or an agent's skill dir, or is in `builtin-skills.txt`.
3. `git add vendor/NAME third-party.tsv && git diff --cached`. The files are new, so plain `git diff` shows nothing. Read all of it, scripts included. Start with the audit list that `add` printed.
4. Commit, then `bin/install` to link it.

Two checks guard against a skill that runs code or sends data without your knowledge:

- **Audit.** `add` and `update` run `bin/audit` on the changed files. It lists plugin files, executables, binaries, network calls, secret reads, hidden text and phrases that address the model. `bin/vendor audit [NAME]` runs it on demand. It does not prove that a skill is safe: code written to hide its intent passes a pattern scan. It tells you where to read first.
- **Plugin allowlist.** A skill with `.claude-plugin/`, `.codex-plugin/`, `hooks/hooks.json` or `.mcp.json` loads as a plugin, so it can run code with no prompt from you. `bin/install` links it only when `plugins-allowed.txt` lists it. If `add` or `update` turns an unlisted skill into a plugin, `bin/vendor` removes its links and stops. Add the name to `plugins-allowed.txt` only after you read its hooks, servers and subagents.

Some skills are part of a plugin and use files outside their own folder, such as `${CLAUDE_PLUGIN_ROOT}/resources/` or the plugin's subagents. For those, vendor the whole repo with PATH `.`: `bin/vendor add egm google/elephant-goldfish-model .`. Claude Code loads the copy as a plugin (`egm@skills-dir`) with its skills and subagents. Codex finds the skills in its `skills/` dir. `vendor/.gitignore` re-includes every file, so that a global ignore rule such as `.vscode/` cannot drop a file from the copy.

Skills that say to install with `npx`: do not run the `npx` command. It runs unpinned code as you before you can read it, and its copy goes outside this repo. Most of these installers only copy a folder from a GitHub repo, so use `bin/vendor add` for that repo and folder. Some packages also install a CLI, an MCP server or a build step that the skill needs. For those:

1. Read the package source first. `npm pack --ignore-scripts PKG` in an empty dir gets the files without running them.
2. Install the tool the skill needs on its own, at a pinned version.
3. Vendor only the skill folder.
4. If the skill cannot work without code that the `npx` package runs, stop and ask before you install it.

Updating:

1. `bin/vendor check` to see what moved upstream.
2. `bin/vendor update NAME` (or `NAME <sha-or-tag>`) copies upstream over `vendor/NAME` and repins `third-party.tsv`.
3. `git diff vendor/NAME third-party.tsv`. Skills run with the agent's permissions, so read the diff of every add and update.
4. Commit to accept, or `git checkout -- vendor/NAME third-party.tsv` to reject.

The installed links point into this repo. An update is live when the files change. Only an added or removed skill needs `bin/install` again.

A skill folder that holds `.claude-plugin/plugin.json` also loads in Claude Code as a plugin, `NAME@skills-dir`. Its `hooks/hooks.json` then runs in every Claude Code session. Codex does not read it. `asd-ste100` is one of these: its four hooks (`UserPromptSubmit`, `PreToolUse` on Bash, `PostToolUse`, `Stop`) are active. `skills/workmux-status` is another: it has no upstream skill, only the five status hooks of the workmux Claude plugin, copied by hand. Compare them with upstream after a workmux upgrade. Before you add a skill, look for a plugin manifest. `claude plugin list` shows which plugins load.

Keep local changes out of `vendor/`: `update` overwrites them. To customise a third-party skill, copy it into `skills/` under its own name and drop the vendored one.

## Writing skills for both agents

Both read `name` and `description` from `SKILL.md` frontmatter. Put the trigger conditions there. Other frontmatter (`allowed-tools`, `argument-hint`) is Claude Code's. Write the body so the skill still works without it. Codex reads optional UI metadata from `agents/openai.yaml`.
