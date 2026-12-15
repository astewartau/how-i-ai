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
| Documents | OneDrive, in a documented folder structure | Papers, grants, talks, PDFs, reviews. For example `research/{grants,presentations,projects,reference}`, `teaching/`, `supervision/`. Results and figures copied here get a README beside them (see below). |
| Notes, to-do | OneDrive `notes/` (an Obsidian vault) | See [Notes vault](07-notes-vault.md). |
| Waiting to be backed up | `~/work/outbox/YYYY-MM-DD-slug/` (on Bunya `$SCR/outbox/`) | Copies waiting for RDM or another backup that isn't available yet. README required: what, where it goes, what it waits on. Emptied once the copy is verified. |
| Temporary | The session scratchpad; large files in `~/work/scratch-large/YYYY-MM-DD-slug/` (on a cluster, its temp space) | Nothing may depend on it: no envs, no results, no notes. Gone after 30 days. |

On Bunya the same shape lives under scratch: `$SCR/projects/<project>/{data,work,env}`. See [Bunya](04-bunya.md).

## The project shape

```
~/work/projects/<project>/
  README.md               what the project is, its status and privacy class
  work/YYYY-MM-DD-slug/   one piece of work; README required
  data/YYYY-MM-DD-slug/   copies of data and promoted results; read-only; README required
  env/                    the project's Python environment, if it has one
```

The slug says what the work is: `2026-11-26-phantom-sweep`, not `pr-123`.

## READMEs

Every README starts with a short header of `key: value` lines between `---` lines, the same format as the notes vault, followed by free text. The templates are in [`templates/`](../templates/) (read from `~/code/how-i-ai/templates/` once the repo is cloned). A header for a piece of work:

```
---
goal: find why run-2's susceptibility map saturates
status: done
updated: 2026-12-04
kind: throwaway
code: QSM.rs@f685cc2; scripts in scripts/
---
# 2026-12-04-run2-saturation

The first stage that goes wrong is phase unwrapping...
```

**Dates.** The date in the folder name is when the work started or the data was copied. It never changes. `updated:` is the last time anything in the folder changed, the same key as in the notes vault.

**Status**, the same words as the notes vault: `active`, `waiting` (on someone or something), `parked` (set aside for now), `done`, `abandoned`.

**Privacy class:** `public`, `cleared`, `patient`, `ukb`, or `private-<name>`. Set it once in the project README; a folder only needs its own `privacy:` when it differs. Private classes (`patient`, `ukb`, `private-*`) are owner-only: `chmod -R go-rwx`, and jobs that write them start with `umask 077`.

## Project README

Recommended for every project, because it carries the privacy class for everything inside.

- Required: `purpose`, `status`, `privacy`.
- Optional: `owner`, `repos`, `updated`.

## work/

One folder per piece of work: a run, a bug hunt, an analysis. A long campaign is one long-lived folder.

- Write the README first, from [`templates/work-README.md`](../templates/work-README.md).
- One piece of work keeps one folder. Coming back to it later, carry on in that folder (and update `updated:`) instead of starting a copy.
- No old copies: when a newer version exists, delete the older copy of data, code, drafts or figures. Keep the final version, the code (in git) and the inputs. Results of an experiment are outcomes, not old copies: keep those, small.
- Required: `goal`, `status`, `updated`, `kind`. Once a consequential piece of work is `done`, `backup` is required too.
- Optional: `inputs`, `code` (repo@commit), `outputs`, `owner` (so others leave it alone), `privacy`.
- `claude`: which Claude account and chat is working here now, so a person with several accounts or chats knows where to pick the work up. Set it when a chat starts the work or takes it over, never on every edit: `claude-whoami` (in `guards/`) prints the account and session; add the chat's title in quotes when the chat can see it (a remote session's `get_session` tool gives it). Each change also gets a dated line in a `## Sessions` list at the end of the README (started, took over from, handed over to), so the history stays readable. Agents a chat starts work under that chat's line; they don't change it.
- `kind` is one of two:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder, back it up (RDM, OneDrive or GitHub), and record where in both READMEs.
  - **throwaway**: bug hunts, test runs. When it ends, keep the README, numbers and figures and delete the bulk data.

There are no "keep" or "delete" fields. Deleting what is no longer needed is the default once the important parts are backed up or archived; the `finish-work` skill does it.

A work folder that produces results anyone may need again has a `run.sh` that reproduces them in one command: it runs the scripts, submits the cluster jobs and executes any notebook from start to end, and writes job IDs and the code commit to `logs/`. Notebooks are fine for exploring and for figures; `run.sh` is what makes the folder rerunnable, and agents can run and check it easily.

## data/

Untouched copies of external data, and results promoted from `work/`.

- Make it read-only straight after copying: `chmod -R a-w <dir>`.
- README from [`templates/data-README.md`](../templates/data-README.md). Required: `what`, `source`, `manifest` (file list and checksums, or the manifest file's name), `backup` (or "not needed: copy of <source>"), `updated`. Optional: `by`, `changed` (only if it changed since it was copied), `privacy`.
- Shared data lives in one project's `data/`; other projects refer to it by path. Never keep a second copy.

## Where Claude may write

Only the person keeps things outside the layout. Claude writes only in:

- a dated work folder (README first), a `data/` folder, a project's `env/`, the outbox, and the fixed folders the machine file lists;
- a repo the task changes;
- the documented documents folders (OneDrive) and the notes vault, following their rules;
- the session scratchpad, for files only this session needs;
- tool and config folders, when changing them is the task.

A task needs a work folder as soon as it writes a file anyone may want after the session ends: a script, a result, a figure, an edited or converted document, a log worth reading. That includes quick one-off requests. An answer in the chat, or files needed only while the task runs, need no folder.

Claude never writes at the top of home, in Downloads or Desktop, at the top of a root, in the code folder outside a repo, in the folder the session started in just because it started there, or beside an input that lives somewhere else.

An input from elsewhere (a download, an email attachment, another folder, a path the person names) comes into the layout first: data to a new `data/YYYY-MM-DD-slug/` (copy, README, read-only), a single document to the work folder's `inputs/`. The original path goes in the README's `inputs:`. Outputs go in the work folder, never beside the original. The original is the person's: Claude offers to move or delete it and leaves it alone until told.

**Temporary files.** Small ones go in the session scratchpad (Claude Code gives each session one). Large ones go in `~/work/scratch-large/YYYY-MM-DD-slug/`, one dated folder per piece of temporary work, named after the work folder it serves. Nothing may depend on scratch: no envs (they go in `projects/<p>/env/`), no results and no notes (they go in the work folder). The check lists anything there older than 30 days, and `finish-work` or the tidy-up deletes it.

When the person points at a loose file, Claude offers to bring it into the layout (`where-does-this-go`) and never adds files beside it. The `guard-writes` hook (`settings/`) enforces this: a write elsewhere shows the person a permission prompt with the reason, and only the person can approve it.

The person's own places (home, Downloads, Desktop, and anything listed in `OWNER_KEEPS`) are theirs to tidy. When Claude comes across loose files there, for any reason, it may suggest a tidy; it never moves, renames or deletes anything there on its own initiative, only when asked.

## Rules I give agents

- The rules above. New work goes in a new dated `work/` folder, README written first. Nothing loose at the top of `~/work`.
- When work ends: follow the `finish-work` skill. Update the README, promote and back up consequential results, push code, and delete temporary files, caches and the bulk of throwaway work.
- Results or figures copied to a documents folder (OneDrive or similar) get a `README.md` in that folder, written at the moment of copying, from [`templates/results-README.md`](../templates/results-README.md): the question, the answer in plain words, how it was made (data, code commit, seed, software versions), the key numbers, the limits, what each file is, and where the work folder and its `run.sh` are. A parent folder gets a short README pointing to its subfolders. These copies are what people open later, away from the work folder, so they must make sense on their own.
- To move something other scripts use: move it, leave a symlink at the old path, update the references, then remove the symlink.
- Before deleting anything on a cluster, check that no running or pending job uses it, including through variables in sourced scripts.

## Checking it

[`layout/check-layout.sh`](../layout/check-layout.sh) is read-only. It sorts what it finds into two groups:

- **serious**: a folder with no README, private data that others can read, a `data/` folder that is writable, consequential work marked done with no backup, a missing root, and anything loose: at the top of a root, at the top of home (`HOME_ROOT`, `HOME_ALLOWED`, plus dot folders named in `HOME_DOT_FORBIDDEN` such as `.venvs`), or in a code folder that isn't a git repo (`CODE_ROOTS`, `CODE_ALLOWED`). An env in temporary space (`SCRATCH_DIRS`) is serious too, because something depends on it;
- **minor**: blank or placeholder fields, unknown status or kind words, bad folder names, leftover links, exceptions past their date and every item inside an exception folder, envs inside work folders (they belong in `env/`), and items in temporary space that are undated or older than `SCRATCH_MAX_DAYS` (default 30).

Only the person keeps things outside the layout, and they list what they keep in the config's `OWNER_KEEPS` (full paths); the check never reports those. Anything else loose was left by a session, which is why it counts as serious.

An outbox item with no README is serious, like any other folder. `backup: pending: <where>` labels work that waits on the outbox, but it still counts as no backup.

Exceptions (an old top-level folder or link kept while scripts still use it) go in the config's `TOP_LEGACY` as `name:YYYY-MM-DD`, the date by which it should be gone, with an owner in your notes. Without a date, an exception never gets cleared. Only the person adds an exception: Claude proposes one, with the reason and a date, and adds it after a yes.

`check-layout.sh --serious` lists only the serious ones, and `--count` prints just their number. I show that number in the session-start health line (`guards/vm-health --hook`) on every machine that runs Claude, so serious problems get noticed. A machine with no config says so in that line instead of staying silent. Minor ones get fixed in batches during a weekly tidy-up (`tidy-check` skill).

Settings live in `~/.config/work-layout/`: the first of `<host>.conf` (from `hostname -s`), `<slurm cluster>.conf` and `default.conf`. Start from [`layout/example.conf`](../layout/example.conf); on Bunya use [`layout/bunya.conf`](../layout/bunya.conf) as `default.conf`, since the check runs on a compute node whose name changes. The same file holds `WRITE_ALLOWED`, the places the `guard-writes` hook lets Claude write, so the check and the hook can't disagree. Only the person edits it.

## Migrating

Nothing has to move on day one. Start new work in the new layout, and move old folders as each piece of work finishes.

READMEs written in the earlier format (`Goal: ...` lines under the title) still count, and are listed as `old-format`. [`layout/migrate-readmes`](../layout/migrate-readmes) converts them: run it on a root to see what would change, then with `--apply`.
