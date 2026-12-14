---
name: tidy-check
description: Check the work layout for problems (missing or incomplete READMEs, writable data folders, private data with open permissions, finished work with no backup, loose files) and propose fixes. Deletes nothing without asking. Use for a weekly tidy-up or when asked to check the layout.
---

# Tidy check

1. **Run the check**: `~/work/check-layout.sh`. It is read-only.
2. **Group the findings** by kind and say in one line what each kind means.
3. **Fix what is safe without asking**: fill in README fields you can work out from the folder's contents and git history, and `chmod -R a-w` on `data/` folders reported as writable.
4. **Propose the rest**, one line per item, with a recommendation: where a loose item belongs (see the `where-does-this-go` skill), which finished work needs a backup, which temporary folders could be deleted.
5. **Never delete** anything that isn't clearly temporary or rebuildable without an item-by-item yes. Before deleting or moving anything a running job might use, check the running jobs first.
