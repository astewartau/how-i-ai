# CLAUDE.md

Claude Code reads `CLAUDE.md` files at the start of every session:

- `~/.claude/CLAUDE.md`: your own instructions, for every project on this machine;
- `CLAUDE.md` in the folder Claude starts in, and in its parent folders: instructions for that project.

A line `@path/to/file.md` inside a `CLAUDE.md` imports another file in full.

## Three files, one copy of each rule

Every session loads three files, and each thing is written in exactly one of them:

| File | Holds | Where it lives |
|---|---|---|
| [`RULES.md`](../RULES.md) | The rules: where things go, where Claude may write, moving and deleting, code branches, file budgets, resources, data permissions, secrets and the person's decisions | This repo, imported from your clone at `~/code/how-i-ai`. The same for everyone; `git pull` brings in changes |
| `MY-COMPUTERS.md` | Facts about your computers: machines, connections, accounts, roots, documents and notes, projects and their data permissions, rules that never bend, and any deliberate override of `RULES.md` | Your private repo. Start from [`templates/my-computers.md`](../templates/my-computers.md) |
| `machines/<machine>.md` | Which machine this is, its layout, and what only it has (guards, services, mounts) | Your private repo, linked as `~/.claude/CLAUDE.md`. Start from [`templates/machine.md`](../templates/machine.md) |

The machine file imports the other two:

```
@~/code/how-i-ai/RULES.md
@~/code/<private-repo>/MY-COMPUTERS.md
```

Your files hold facts only. If you want a rule to work differently for you, write it under "Where I differ from how-i-ai" in `MY-COMPUTERS.md`, as an override with the reason, so a session knows which one wins. Don't copy rules from `RULES.md` into your files: two copies drift apart.

## Keeping it in a private repo

```
~/code/<private-repo>/
  MY-COMPUTERS.md         facts shared by every machine
  machines/<machine>.md   one per machine, linked as ~/.claude/CLAUDE.md
  layout/<hostname>.conf  each machine's layout check and write-guard config
  BUNYA.md                your cluster details (account, project space, RDM collections), read when needed
```

On each machine:

```
ln -s ~/code/<private-repo>/machines/<machine>.md ~/.claude/CLAUDE.md
ln -s ~/code/<private-repo>/layout/<hostname>.conf ~/.config/work-layout/<hostname>.conf
```

Editing a file in the repo changes what every session reads, with nothing to copy. A user timer runs `git pull --ff-only` on the repo (and on `~/code/how-i-ai`) every hour, so a change made on one machine reaches the others within the hour.

## What stays out

- Anything only some tasks need. That goes in a guide or a skill, with a one-line pointer.
- Secrets. `MY-COMPUTERS.md` may say `~/.secrets.env` exists, never what is in it.
- History: what changed, when, and incidents. That goes in commit messages and PR bodies. A reason a rule needs is written as a present fact (`RULES.md`, "Files stay small").

## Other AI tools: AGENTS.md

Claude Code reads `CLAUDE.md`; most other coding agents (Codex, Copilot, Cursor, Gemini CLI) read `AGENTS.md`. So that a repo works for everyone in the group, whatever tool they use:

- Put the repo's instructions in `AGENTS.md` (start from [`templates/project-AGENTS.md`](../templates/project-AGENTS.md)).
- Add a `CLAUDE.md` next to it holding one line, `@AGENTS.md`. Claude Code then loads the same file.
- For the machine file, point each tool's own location at the same file in your private repo (for Claude Code `~/.claude/CLAUDE.md`, for Codex `~/.codex/AGENTS.md`). Only Claude Code follows `@` imports, so with other tools keep the machine file self-contained or accept that they see less.

## Size

The budget for everything loaded at session start is in `RULES.md` ("Files stay small"), and why it matters is in [Principles](01-principles.md). `guards/vm-health --hook` counts it at the start of every session: the words in `~/.claude/CLAUDE.md`, each `CLAUDE.md` from the start folder up to `/`, their `@` imports, the memory index of the start folder's repository ([Memory](09-memory.md)) and the descriptions of the person's own skills in `~/.claude/skills/` (skills synced in from claude.ai are not counted), against `WORD_BUDGET` (default 3,000). It warns when the count is over.
