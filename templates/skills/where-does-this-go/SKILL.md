---
name: where-does-this-go
description: Given a file or folder (a download, a dataset, a PDF, an old analysis, something loose), work out what it is and where it belongs in the documented layout, then propose the move. Use when the person asks where something should go, when you find something loose, or when asked to work on a file outside the layout (in Downloads, on the Desktop, an attachment).
---

**The person's own places** (home, Downloads, Desktop, anything in `OWNER_KEEPS`): only suggest. Never move, rename or delete anything there unless the person asks for that item.

# Where does this go?

0. **If the person wants work done on it**, start the work with the `new-work` skill and bring the file in (copy it to the work folder's `inputs/`, or to a new `data/` folder if it is data); never write beside it. Offer to move the original into the layout too; it stays where it is until they say.
1. **Work out what it is.** Look at the name, type, contents (headers only for data; never print personal information: RULES.md, "Data permissions"), any README nearby, and where it came from. If it's unclear, ask one short question.
2. **Find its place** from the person's file (roots, documents folders) and `RULES.md`:
   - code → a repo in `~/code`;
   - an analysis or its outputs → `~/projects/<project>/work/YYYY-MM-DD-slug/` (the date it started);
   - a copy of data → `~/projects/<project>/data/YYYY-MM-DD-slug/` (the date it was copied), read-only, with a README; new data also needs its permissions preset: ask the person (`~/code/how-i-ai/templates/data-permissions.md`) and write it in the README's `permissions:` line;
   - a paper, grant, talk or PDF → its documented OneDrive folder;
   - a note or a task → the notes vault, following its `Conventions.md`;
   - temporary → the session scratchpad, or the `tmp/` of the work folder it serves; a cache → `~/.cache`; delete it if it is clearly rebuildable;
   - built pages a preview service serves → `~/projects/<project>/previews/<name>/`, listed in that `previews/README.md`;
   - a decision or a status note → the file it governs: the project README, the repo's `CONTRIBUTING.md` or `CLAUDE.md`, the notes vault's to-do list;
   - an environment → the project's `env/`, rebuilt from a lock file;
   - something the person keeps outside the layout on purpose → leave it, and offer to add it to `OWNER_KEEPS` in the layout config (only the person edits that file).
3. **Check for an existing home.** If the same data is already in some project's `data/`, refer to that one; never keep a second copy.
4. **Propose, then wait.** Say what it is, where it should go and why, and the README header you would write (from `~/code/how-i-ai/templates/`). Move it only after a yes. Use `mv`, and in the same step fix everything that names the old path (scripts, jobs, configs, links, venv editable-install files); if something can't be fixed now, leave the item where it is. Never leave a link at the old path.
