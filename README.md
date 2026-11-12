# agent-skills

Skills shared by Claude Code and Codex across machines.

- `skills/`: skills I wrote.
- `vendor/`: third-party skills, copied verbatim from upstream and pinned in `third-party.tsv` (name, GitHub repo, path, commit).

## New machine

```sh
git clone <remote> ~/.repos/agent-skills
~/.repos/agent-skills/bin/install
```

`bin/install` symlinks each skill into `~/.claude/skills/` (Claude Code) and `~/.agents/skills/` (Codex). It links skills one by one because both dirs also hold skills managed elsewhere: claude.ai sync (`~/.claude/skills/synced/`) and packages such as Homebrew `peon-ping`. A dir that already exists is skipped; `--replace` moves it to `~/.local/state/agent-skills/backup/` first. Rerun after adding or removing a skill: it also prunes links to deleted ones. Pass other skill repos as arguments to link them too (`bin/install ~/.repos/agent-skills ~/.repos/agent-skills-work`); they need only a `skills/` dir.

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
2. `bin/vendor add writing-for-agents mattpocock/skills skills/productivity/writing-for-agents`. NAME is the folder name it gets here and in the agents' skill dirs; keep it equal to the `name:` in `SKILL.md`.
3. `git add vendor/NAME third-party.tsv && git diff --cached`. The files are new, so plain `git diff` shows nothing. Read all of it, scripts included.
4. Commit, then `bin/install` to link it.

Updating:

1. `bin/vendor check` to see what moved upstream.
2. `bin/vendor update NAME` (or `NAME <sha-or-tag>`) copies upstream over `vendor/NAME` and repins `third-party.tsv`.
3. `git diff vendor/NAME third-party.tsv`. Skills run with the agent's permissions, so read the diff of every add and update.
4. Commit to accept, or `git checkout -- vendor/NAME third-party.tsv` to reject.

The installed links point into this repo, so an update is live as soon as the files change; only an added or removed skill needs `bin/install` again.

Keep local changes out of `vendor/`: `update` overwrites them. To customise a third-party skill, copy it into `skills/` under its own name and drop the vendored one.

## Writing skills for both agents

Both read `name` and `description` from `SKILL.md` frontmatter; put the trigger conditions there. Other frontmatter (`allowed-tools`, `argument-hint`) is Claude Code's; write the body so the skill still works without it. Codex reads optional UI metadata from `agents/openai.yaml`.
