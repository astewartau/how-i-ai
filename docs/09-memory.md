# Memory

Claude Code keeps its own notes as it works: its memory. Each memory is a small markdown file, and an index file, `MEMORY.md`, lists them one line each. The index is loaded at the start of every session; Claude reads a memory file when its line looks relevant.

Memory is where Claude records what it learns from me: a correction, a preference, the state of a project, where something is. `CLAUDE.md` holds the facts I write on purpose. Both are loaded every session, so both count toward the same budget.

## Memory belongs to where a session starts

Memory is stored per project. The project is the git repository a session starts in (all its subfolders and worktrees share one memory), or the folder itself when it isn't inside a repository. A session started in `~/work` does not see what a session started in `~/code` learned, and the other way round.

So I start every session from one folder (`~/code`), including the Remote Control service. Anything every session must know, wherever it starts, goes in `~/.claude/CLAUDE.md` or a file it imports.

## Keeping it small

Memory grows quietly, and a long index is followed less reliably. My rules, written in my shared `CLAUDE.md` so Claude applies them:

- **One fact per file**, at most a screen long. For a correction or a project fact, add why, and how to apply it.
- **The index stays short**: one line per memory, a short hook on each, under about 100 lines.
- **Link related memories** to each other by name, so one leads to the next.
- **Update before adding.** If a memory already covers the subject, change that one.
- **Delete memories that turn out to be wrong.**
- **Don't save what the code already says.** Once a repo's `CONTRIBUTING.md` or `CLAUDE.md` covers a convention, the memory shrinks to a one-line pointer, or goes.
- **The budget**: everything loaded at session start (every `CLAUDE.md`, what they import, and the memory index) stays under about 200 lines.

A weekly tidy-up checks the budget and proposes merges and deletions, which I approve.

## What I ask it to remember

- Corrections and preferences: "plain writing, no buzzwords", "no screenshots unless I ask".
- Decisions and their reasons, with the date.
- Where things are that aren't in the layout: a dashboard, an external data source, who to ask.
- Work in progress that will outlast a session, as a pointer to the work folder or handover note that has the detail.
