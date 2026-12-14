# CLAUDE.md

Claude Code reads `CLAUDE.md` files at the start of every session:

- `~/.claude/CLAUDE.md`: your own instructions, for every project on this machine;
- `CLAUDE.md` in the folder Claude starts in, and in its parent folders: instructions for that project.

A line `@path/to/file.md` inside a `CLAUDE.md` imports another file in full.

## What I put in the machine CLAUDE.md

Start from [`templates/CLAUDE.md`](../templates/CLAUDE.md).

1. **Which machine this is**, and what it is for. If you have several machines, a table of all of them: name, what it is for, which may connect to which.
2. **Where things live**: code, analyses, data, environments, documents, notes. Paths, and what each holds.
3. **The folder layout** for analyses and data, and where the README templates are (`~/code/how-i-ai/templates/`).
4. **Rules that must never bend**: a short list.
5. **Pointers** to guides read only when needed ("For Bunya, read `~/guides/BUNYA.md` first").

## What I keep out

- Anything only some tasks need. That goes in a guide or a skill, with a one-line pointer.
- Secrets. API keys live in a file with mode 600 (`~/.secrets.env`), sourced by the shell; `CLAUDE.md` may say the file exists, never what is in it.
- Long histories. Dated decisions and past incidents go in the relevant guide, kept short.

## Keeping it in a private repo

I keep these files in a private Git repo of my own, checked out at the same path on every machine:

```
machines/<machine>.md   one per machine: which machine this is, and what only it needs
SHARED.md               the machine table, where things live, the rules: the same everywhere
BUNYA.md                guides read only when needed
```

On each machine, `~/.claude/CLAUDE.md` is a symlink to that machine's file:

```
ln -s ~/code/<private-repo>/machines/<machine>.md ~/.claude/CLAUDE.md
```

and the machine file imports the shared one with a line `@~/code/<private-repo>/SHARED.md`. Editing a file in the repo changes what every session reads, with nothing to copy. A user timer runs `git pull --ff-only` on the repo every hour, so a change made on one machine reaches the others within the hour.

The general parts (scripts, templates, skills) stay in a clone of this repo at `~/code/how-i-ai`, and the private repo points to them. `git pull` there brings in fixes.

## Other AI tools: AGENTS.md

Claude Code reads `CLAUDE.md`; most other coding agents (Codex, Copilot, Cursor, Gemini CLI) read `AGENTS.md`. So that a repo works for everyone in the group, whatever tool they use:

- Put the repo's instructions in `AGENTS.md` (start from [`templates/project-AGENTS.md`](../templates/project-AGENTS.md)).
- Add a `CLAUDE.md` next to it holding one line, `@AGENTS.md`. Claude Code then loads the same file.
- For the machine file, point each tool's own location at the same file in your private repo (for Claude Code `~/.claude/CLAUDE.md`, for Codex `~/.codex/AGENTS.md`). Only Claude Code follows `@` imports, so with other tools keep the machine file self-contained or accept that they see less.

## Size

Aim for under about 200 lines in everything loaded at session start, all files together: every `CLAUDE.md`, what they import, and the memory index (see [Memory](09-memory.md)). Shorter files are followed more reliably and cost less context in every session and every agent.
