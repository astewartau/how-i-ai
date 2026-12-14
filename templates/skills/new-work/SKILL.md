---
name: new-work
description: Start a new piece of work (an analysis, a run, a bug hunt, an audit) in the documented layout. Creates the dated work folder under the right project and writes its README before anything else. Use whenever a task will produce files outside a code repo.
---

# New piece of work

1. **Pick the project.** Use the project the person named. If none fits, list the existing projects under `~/work/projects/` and ask, or use `admin` for one-offs. Never create a top-level folder. A new project gets a README from `~/code/how-i-ai/templates/project-README.md`, with its privacy class.
2. **Name the folder** `YYYY-MM-DD-slug`: today's date (check with `date`) and a short slug that says what the work is (`2026-11-26-phantom-sweep`).
3. **Create** `~/work/projects/<project>/work/<name>/`.
4. **Write the README first**, from `~/code/how-i-ai/templates/work-README.md`. Fill in `goal`, `status: active`, `updated:` today and `kind`. Add `inputs`, `code` and `owner` when they are known. Leave out optional lines you can't fill; don't leave placeholder text.
5. **Work inside the folder.** Scripts, logs (`logs/`), results. Inputs from `data/` folders are referred to by path; never copy data into `work/`.
6. **Keep `updated:` current** as the work changes, and `status:` too (`waiting`, `parked`).
7. **When the work ends**, follow the `finish-work` skill.
