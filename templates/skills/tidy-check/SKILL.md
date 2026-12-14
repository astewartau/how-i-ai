---
name: tidy-check
description: Check the work layout for problems (missing READMEs, private data others can read, writable data folders, finished work with no backup, blank fields, loose files) and fix them, serious ones first. Deletes nothing without asking. Use for a weekly tidy-up or when asked to check the layout.
---

# Tidy check

1. **Serious problems first**: `~/code/how-i-ai/layout/check-layout.sh --serious`. It is read-only. For each one:
   - `no-readme`: write the README from the folder's contents, file dates and git history; ask about what you can't work out.
   - `private-open-perms`: `chmod -R go-rwx` on the folder.
   - `data-writable`: `chmod -R a-w` on the folder (write a missing README first).
   - `no-backup`: propose where to back it up; ask before copying anything large.
   Skip folders an active session or running job is working in (check `owner:`, recent changes and running jobs); list them instead.
2. **Then the minor ones**: `~/code/how-i-ai/layout/check-layout.sh`. Group them by kind and fix them in batches: fill blank fields from the folder's contents and git history, convert old-format READMEs (`~/code/how-i-ai/layout/migrate-readmes <root>`, then `--apply`), and add missing project READMEs. Ask about anything you can't work out (status, kind, privacy class).
3. **Propose the rest**, one line per item, with a recommendation: where a loose item belongs (see the `where-does-this-go` skill), leftover links at the top that nothing uses any more, finished work whose bulk data could go.
4. **Never delete** anything that isn't clearly temporary or rebuildable without an item-by-item yes. Before deleting or moving anything a running job might use, check the running jobs first.
5. **Report** the serious and minor counts before and after.
