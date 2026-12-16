# Memory

Claude Code keeps its own notes as it works: its memory. Each memory is a small markdown file, and an index file, `MEMORY.md`, lists them one line each. The index is loaded at the start of every session; Claude reads a memory file when its line looks relevant.

`CLAUDE.md` and `RULES.md` hold what is written on purpose; memory holds what Claude learns along the way. Both are loaded every session, so both count toward the same budget.

## Memory belongs to where a session starts

Memory is stored per project. The project is the git repository a session starts in (all its subfolders and worktrees share one memory), or the folder itself when it isn't inside a repository. A session started in `~/projects` does not see what a session started in `~/code` learned, and the other way round.

So I start every session from one folder (`~/code`), including the Remote Control service. Anything every session must know, wherever it starts, goes in `~/.claude/CLAUDE.md` or a file it imports.

## What memory is for

Memory holds only three kinds of thing:

1. **How the person wants Claude to work**: corrections and preferences ("plain writing, no buzzwords", "no screenshots unless I ask"), with why, and how to apply it. The **Why:** may quote the person, with the date they said it: that is the correction itself, not history (`RULES.md`, "Files stay small").
2. **Facts about people, tools and machines** that no `CLAUDE.md` or guide has: who someone is, how to sign a tool back in, a dashboard's address.
3. **Pointers**: one line saying where the real record is ("the qc project: see its README").

Everything else has a better home, where the next person or session will look for it:

| Not in memory | Where instead |
|---|---|
| A project's facts, state and decisions | The project's README, or the repo's docs |
| A repo's conventions | The repo (`CONTRIBUTING.md`, `AGENTS.md`/`CLAUDE.md`); a memory about one shrinks to a pointer, then goes |
| A big job's state and decisions | Its work folder's README ([docs/10](10-orchestration.md)) |
| Rules for every session | `RULES.md`, or an override in your `MY-COMPUTERS.md` |
| History | Git and the session transcripts |

## Budgets

- **The index**: at most 100 lines, one line per memory with a short hook.
- **One fact per file**, at most a screen long.
- **Update before adding.** If a memory covers the subject, change that one. Link related memories by name.
- **Delete** memories that turn out wrong, and ones whose subject has moved into a README or repo doc.
- The index counts toward the budget for everything loaded at session start (`RULES.md`, "Files stay small"); `vm-health --hook` counts the index of the start folder's repository, along with the skill descriptions.

A weekly tidy-up (`tidy-check`) checks the budgets and proposes merges, moves and deletions, which the person approves.
