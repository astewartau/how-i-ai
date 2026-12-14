# Folder layout

Every kind of thing has one documented place, the same on every machine and on Bunya. This is what lets a new session understand whatever it finds, and know where something new belongs.

## Where each kind of thing goes

| What | Where | Notes |
|---|---|---|
| Code | `~/code/<repo>`, flat | Every repo on GitHub. Never inside `data/`. |
| Analyses | `~/work/projects/<project>/work/YYYY-MM-DD-slug/` | One folder per piece of work, README first. |
| Data | `~/work/projects/<project>/data/YYYY-MM-DD-slug/` | Copies of data and promoted results. Read-only, README required. |
| Environments | `~/work/projects/<project>/env/` | One per project, rebuildable from a lock file in the project's repo. |
| One-offs, admin | `~/work/projects/admin/work/YYYY-MM-DD-slug/` | Tidy-ups, audits, support cases. |
| Documents | OneDrive, in a documented folder structure | Papers, grants, talks, PDFs, reviews. For example `research/{grants,presentations,projects,reference}`, `teaching/`, `supervision/`. |
| Notes, to-do | OneDrive `notes/` (an Obsidian vault) | See [Notes vault](07-notes-vault.md). |
| Temporary | `~/work/scratch-large/` or the cluster's temp space | May be deleted any time. |

On Bunya the same shape lives under scratch: `$SCR/projects/<project>/{data,work,env}`. See [Bunya](04-bunya.md).

## The project shape

```
~/work/projects/<project>/
  README.md               optional: what the project is, owner, status
  work/YYYY-MM-DD-slug/   one piece of work; README required
  data/YYYY-MM-DD-slug/   copies of data and promoted results; read-only; README required
  env/                    the project's Python environment, if it has one
```

The date is the start or copy date. The slug says what the work is: `2026-11-26-phantom-sweep`, not `pr-123`.

## work/

One folder per piece of work: a run, a bug hunt, an analysis. A long campaign is one long-lived folder.

- Write the README first, from [`templates/work-README.md`](../templates/work-README.md): goal, inputs, code (repo@commit), status (`running`, `finished` or `abandoned`), last updated, outputs, kind, backup, what to keep, when it can be deleted.
- Outputs are one of two kinds:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder, back it up (RDM, OneDrive or GitHub), and record where in both READMEs.
  - **throwaway**: bug hunts, test runs. Keep the README, numbers and figures; the bulk data can go.

## data/

Untouched copies of external data, and results promoted from `work/`.

- Make it read-only straight after copying: `chmod -R a-w <dir>`.
- README from [`templates/data-README.md`](../templates/data-README.md): what it is, source, date, who, manifest (file list and checksums), privacy class, whether it changed, backup.
- The privacy class sets permissions: private classes (patient data, UK Biobank, anything marked `private-*`) are owner-only (`chmod -R go-rwx`).
- Shared data lives in one project's `data/`; other projects refer to it by path. Never keep a second copy.

## Rules I give agents

- New work goes in a new dated `work/` folder, README written first. Nothing loose at the top of `~/work`.
- When work ends: delete caches and temporary files you made, promote consequential results to `data/` and back them up, mark the README `finished` with the backup location.
- To move something other scripts use: move it, leave a symlink at the old path, update the references, then remove the symlink.
- Before deleting anything on a cluster, check that no running or pending job uses it, including through variables in sourced scripts.

## Checking it

[`layout/check-layout.sh`](../layout/check-layout.sh) is read-only. It reports folders without a README, READMEs with missing or unfilled fields, writable `data/` folders, private folders with open permissions, finished consequential work with no backup, and loose items at the top. Run it weekly, or ask Claude to.

## Migrating

Nothing has to move on day one. Start new work in the new layout, and move old folders as each piece of work finishes.
