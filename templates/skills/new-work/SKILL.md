---
name: new-work
description: Start a new piece of work (an analysis, a run, a bug hunt, an audit) in the documented layout. Creates the dated work folder under the right project and writes its README before anything else. Use whenever a task will produce files outside a code repo.
---

# New piece of work

1. **Pick the project.** Use the project the person named. If none fits, list the existing projects under `~/work/projects/` and ask, or use `admin` for one-offs. Never create a top-level folder.
2. **Name the folder** `YYYY-MM-DD-slug`: today's date (check with `date`) and a short slug that says what the work is (`2026-11-26-phantom-sweep`).
3. **Create** `~/work/projects/<project>/work/<name>/`.
4. **Write the README first**, from `~/work/templates/work-README.md`. Fill in Goal, Inputs, Code, `Status: running`, `Updated:` today, and the expected Outputs and Kind. Leave Backup, Keep and Delete for later if they aren't known yet, but don't leave the placeholder text.
5. **Work inside the folder.** Scripts, logs (`logs/`), results. Inputs from `data/` folders are referred to by path; never copy data into `work/`.
6. **When the work ends**, update the README: `Status: finished` (or `abandoned`), `Updated:`, what to keep, and where consequential results are backed up. Promote consequential results to a new `data/` folder with its own README.
