---
name: tidy-check
description: Check the work layout for problems (missing READMEs, private data others can read, writable data folders, finished work with no backup, blank fields, loose files) and fix them, serious ones first. Deletes nothing without asking. Use for a weekly tidy-up or when asked to check the layout.
---

**The person's own places** (home, Downloads, Desktop, anything in `OWNER_KEEPS`): only suggest. Never move, rename or delete anything there unless the person asks for that item.

# Tidy check

1. **Serious problems first**: `~/code/how-i-ai/layout/check-layout.sh --serious`. It is read-only. For each one:
   - `no-readme`: write the README from the folder's contents, file dates and git history; ask about what you can't work out.
   - `private-open-perms`: `chmod -R go-rwx` on the folder.
   - `data-writable`: `chmod -R a-w` on the folder (write a missing README first).
   - `no-backup`: propose where to back it up; ask before copying anything large. If the backup can't be made now, stage it in the outbox with a README and set `backup: pending: ...` (finish-work, step 2).
   - `no-readme` on an outbox item: write its README (what it is, where it goes, what it waits on).
   - `loose-top`, `loose-home`, `loose-code`, `loose-project`: something outside the layout, links included. Work out what it is and propose where it goes (`where-does-this-go` skill), or, if the person keeps it there on purpose, that they add it to `OWNER_KEEPS`. Move nothing without a yes.
   - `scratch-env`: an env in temporary space. Propose rebuilding it in the project's `env/` from a lock file, repointing what uses it, then deleting it.
   Skip folders an active session or running job is working in (check `owner:`, recent changes and running jobs); list them instead.
2. **Then the minor ones**: `~/code/how-i-ai/layout/check-layout.sh`. Group them by kind and fix them in batches: fill blank fields from the folder's contents and git history, convert old-format READMEs (`~/code/how-i-ai/layout/migrate-readmes <root>`, then `--apply`), and add missing project READMEs. Ask about anything you can't work out (status, kind, privacy class).
3. **Propose the rest**, one line per item, with a recommendation: where a loose item belongs (see the `where-does-this-go` skill), leftover links at the top that nothing uses any more, finished work whose bulk data could go.
   - `old-setting`: `TOP_LEGACY` or `WRITE_EXCEPTIONS` is still in the config; they are no longer read. Tell the person (only they edit the config).
   - A link that something still uses: find every reference (scripts, configs, units, scheduled tasks, memory, venv editable-install files), propose the fixes, and remove the link in the same step once they are approved.
   - `home-git`: a git repo at the top of home. Propose where it goes.
   - `scratch-stale`, `scratch-undated`: temporary items older than the limit, or not in a dated folder. Propose deleting them, or moving what matters into a work folder.
   - `work-env`: an env inside a work folder. Propose the project's `env/` instead.
   - The write guard's log (`~/.local/state/guard-writes.log`): read the week's `ask` and `deny` lines. Repeated asks for the same place mean either a missing rule in `WRITE_ALLOWED` or a habit to fix; propose which to the person.
   - Outbox items still `waiting`: check whether what they wait on is fixed, and say so.
   - Files that only grow (a log or list nothing finishes or rewrites) and memory over its budget (index over 100 lines, files over a screen): propose what to rewrite, fold into a README or delete.
   - Open code branches (`branch-status`): list ones with no goal commit or no change for a month, and ask what to do with each.
4. **Never delete** anything that isn't clearly temporary or rebuildable without an item-by-item yes. Before deleting or moving anything a running job might use, check the running jobs first.
5. **Report** the serious and minor counts before and after.
