---
name: tidy-check
description: Check the work layout for problems (missing READMEs, data the group may not see left open in a group folder, writable data folders, finished work with no backup, blank fields, loose files) and fix them, serious ones first. Deletes nothing without asking. Use for a weekly tidy-up or when asked to check the layout.
---

# Tidy check

1. **Serious problems first**: `~/code/how-i-ai/layout/check-layout.sh --serious`. It is read-only. For each one:
   - `no-readme`: write the README from the folder's contents, file dates and git history; ask about what you can't work out.
   - `no-permissions`: a `data/` folder with no `permissions:` line of its own or from its project. Ask the person which preset applies (`~/code/how-i-ai/templates/data-permissions.md`) and write it in the project README, or set `ask` until they answer.
   - `open-to-group`: a folder in a group root (`GROUP_ROOTS`) whose data the group may not see (Q3 isn't `yes`; the `ask` preset and an unrecognised line count), and which is still open to the group. Close it: `chmod -R go-rwx <folder>`, after checking no running job of someone else's reads it.
   - `no-root`: a folder named in the layout config (a root, a checked top or a code root) that doesn't exist. Ask the person whether to fix the config (only they edit it) or create the folder.
   - `no-backup`: propose where to back it up; ask before copying anything large. If the backup can't be made now, leave it in place and set `backup: pending: ...` (finish-work, step 2); the check then lists it as minor.
   - `loose-top`, `loose-home`, `loose-code`, `loose-project`, `loose-preview`: something outside the layout, links included. Work out what it is and propose where it goes (`where-does-this-go` skill), or, if the person keeps it there on purpose, that they add it to `OWNER_KEEPS`. Move nothing without a yes.
   Skip folders an active session or running job is working in (check `owner:`, recent changes and running jobs); list them instead.
2. **Then the minor ones**: `~/code/how-i-ai/layout/check-layout.sh`. Group them by kind and fix them in batches. `no-fields`, `missing-field`, `unfilled-field`, `bad-status`, `bad-kind`: fill or fix the fields from the folder's contents and git history. `bad-name`: rename the folder to `YYYY-MM-DD-slug` (a move: fix every reference in the same step; RULES.md, "Moving and deleting"). `data-writable`: once the data is complete, `chmod -R a-w` on the folder (write a missing README first). `broken-link`: delete the link, after checking nothing names its path. `unknown-permissions`: the line doesn't start with a preset or `ask`; rewrite it from the README's notes (preset, then answers that differ; `~/code/how-i-ai/docs/12-data-permissions.md`), or set `ask` and ask the person. Ask about anything you can't work out (status, kind, a project's preset).
3. **Propose the rest**, one line per item, with a recommendation: where a loose item belongs (see the `where-does-this-go` skill), leftover links at the tops that nothing uses any more, finished work whose bulk data could go.
   - A link that something still uses: find every reference (scripts, configs, units, scheduled tasks, memory, venv editable-install files), propose the fixes, and remove the link in the same step once they are approved.
   - `tmp-left`: a `tmp/` in done or abandoned work. Propose deleting it (finish-work does this), after moving anything that matters into the work folder.
   - `work-env`: an env inside a work folder. Propose the project's `env/` instead.
   - `no-preview-readme`: write the project's `previews/README.md` (name, service, port, URL path for each preview).
   - The write guard's log (`~/.local/state/guard-writes.log`): read the week's `ask` and `deny` lines. Repeated asks for the same place mean either a missing rule in `WRITE_ALLOWED` or a habit to fix; propose which to the person.
   - `backup-pending`: check whether what it waits on is fixed, and say so.
   - Files that only grow (a log or list nothing finishes or rewrites) and memory over its budget (index over 100 lines, files over a screen): propose what to rewrite, fold into a README or delete.
   - Open code branches (`~/code/how-i-ai/branches/branch-status`): list ones with no goal commit or no change for a month, and ask what to do with each.
4. **Ask before deleting** anything you didn't create or that isn't clearly temporary or rebuildable: list it, and one OK covers the listed batch. Before deleting or moving anything, check what is running (RULES.md, "Moving and deleting").
5. **Report** the serious and minor counts before and after.
