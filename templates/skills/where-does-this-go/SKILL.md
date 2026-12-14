---
name: where-does-this-go
description: Given a file or folder (a download, a dataset, a PDF, an old analysis, something loose), work out what it is and where it belongs in the documented layout, then propose the move. Use when the person asks where something should go, or when you find something loose.
---

# Where does this go?

1. **Work out what it is.** Look at the name, type, contents (headers only for data; never print record-level data about people), any README nearby, and where it came from. If it's unclear, ask one short question.
2. **Find its place** from the table in `CLAUDE.md`:
   - code → a repo in `~/code`;
   - an analysis or its outputs → `~/work/projects/<project>/work/YYYY-MM-DD-slug/` (the date it started);
   - a copy of data → `~/work/projects/<project>/data/YYYY-MM-DD-slug/` (the date it was copied), read-only, with a README;
   - a paper, grant, talk or PDF → its documented OneDrive folder;
   - a note or a task → the notes vault, following its `Conventions.md`;
   - temporary → `~/work/scratch-large/`, or delete if it is clearly rebuildable.
3. **Check for an existing home.** If the same data is already in some project's `data/`, refer to that one; never keep a second copy.
4. **Propose, then wait.** Say what it is, where it should go and why, and the README header you would write (from `~/code/how-i-ai/templates/`). Move it only after a yes. Use `mv`, and if anything might still use the old path (scripts, jobs, links), leave a symlink there.
