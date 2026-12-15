---
name: new-work
description: Start a new piece of work (an analysis, a run, a bug hunt, an audit, a quick one-off) in the documented layout. Creates the dated work folder under the right project and writes its README before anything else. Use whenever a task will write a file anyone may want after the session ends (a script, result, figure, edited or converted document), including quick one-off requests and work on a file that lives elsewhere (Downloads, an attachment).
---

# New piece of work

A task needs a work folder as soon as it writes a file anyone may want after the session ends. Files needed only while the task runs go in the session scratchpad instead.

1. **Pick the project.** Use the project the person named. If none fits, list the existing projects under `~/projects/` and ask, or use `admin` for one-offs. Never create a folder at the top of a root, of home or of the code folder. A new project gets a README from `~/code/how-i-ai/templates/project-README.md`, with its `permissions:` line and the repos it uses (`repos:`). Read the project README first: its decisions apply to this work.
2. **Name the folder** `YYYY-MM-DD-slug`: today's date (check with `date`) and a short slug that says what the work is (`2026-11-26-phantom-sweep`).
3. **Create** `~/projects/<project>/work/<name>/`. Unless the project's `permissions:` say `everything publishable`, the project must sit inside a folder only its owner can open (RULES.md): a home or user scratch is; in shared project space, check the project folder is `chmod 700` before any file goes in.
4. **Write the README first**, from `~/code/how-i-ai/templates/work-README.md`. Fill in `goal`, `status: active`, `updated:` today, `kind`, and `claude:` (run `claude-whoami`; add this chat's title in quotes if you can see it), and start a `## Sessions` list with today's line. Add `inputs`, `code` and `owner` when they are known. Leave out optional lines you can't fill; don't leave placeholder text.
5. **Bring inputs in, work inside the folder.** Inputs already in a `data/` folder are referred to by path. An input that lives anywhere else (Downloads, an attachment, another folder, a path the person names) comes in first: data to a new `~/projects/<p>/data/YYYY-MM-DD-slug/` (copy, README, `chmod -R a-w`); a single document or file to this folder's `inputs/`. Write the original path in `inputs:`, and offer to move or delete the original; it is the person's and stays where it is until they say. Scripts, logs (`logs/`) and every output go in this folder. Set each tool's output path explicitly; never rely on its default, which is often the input's folder or the current folder. Temporary files go in the session scratchpad, or this folder's `tmp/` if large or needed after the session; nothing may depend on `tmp/`.
6. **Code changes** go on a branch that starts with its goal commit: `~/code/how-i-ai/branches/branch-start <repo> <branch> "<goal>"` (or `git commit --allow-empty -m "Goal: ..."`). Name the branch in the README's `code:`.
7. **Keep `updated:` current** as the work changes, and `status:` too (`waiting`, `parked`).
8. **When the work ends**, follow the `finish-work` skill. Don't set `status: done` any other way: finish-work is what backs up the results and deletes what is no longer needed.
