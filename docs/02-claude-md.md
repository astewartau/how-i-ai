# CLAUDE.md

Claude Code reads `CLAUDE.md` files at the start of every session:

- `~/.claude/CLAUDE.md`: your own instructions, for every project on this machine;
- `CLAUDE.md` in the folder Claude starts in, and in its parent folders: instructions for that project.

A line `@path/to/file.md` inside a `CLAUDE.md` imports another file in full.

## What I put in the machine CLAUDE.md

Start from [`templates/CLAUDE.md`](../templates/CLAUDE.md).

1. **Which machine this is**, and what it is for. If you have several machines, a table of all of them: name, what it is for, which may connect to which.
2. **Where things live**: code, analyses, data, environments, documents, notes. Paths, and what each holds.
3. **The folder layout** for analyses and data, and where the README templates are.
4. **Rules that must never bend**: a short list.
5. **Pointers** to guides read only when needed ("For Bunya, read `~/guides/BUNYA.md` first").

## What I keep out

- Anything only some tasks need. That goes in a guide or a skill, with a one-line pointer.
- Secrets. API keys live in a file with mode 600 (`~/.secrets.env`), sourced by the shell; `CLAUDE.md` may say the file exists, never what is in it.
- Long histories. Dated decisions and past incidents go in the relevant guide, kept short.

## Several machines

I keep the shared part (the machine table, where things live, the rules) in one file in a private Git repo, checked out on every machine and imported from each machine's `~/.claude/CLAUDE.md`. A user timer pulls the repo hourly, so a change made on one machine reaches the others within the hour. Each machine's own `~/.claude/CLAUDE.md` holds only what is specific to it.

## Size

Aim for under 200 lines in everything loaded at session start, all files together. Shorter files are followed more reliably and cost less context in every session and every agent.
