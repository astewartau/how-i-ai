# Folder layout

Every kind of thing has one documented place, the same on every machine and on Bunya. This is what lets a new session understand whatever it finds, and know where something new belongs.

## Where each kind of thing goes

| What | Where | Notes |
|---|---|---|
| Code | `~/code/<repo>`, flat | Every repo on GitHub. Never inside `data/` or on scratch. Worktrees in `~/code/.worktrees/`. |
| Projects | `~/projects/<project>/` | One folder per project, README first: purpose, status, data permissions (if it holds research data), the repos it uses and its lasting decisions. |
| Analyses | `~/projects/<project>/work/YYYY-MM-DD-slug/` | One folder per piece of work, README first. Its temporary files go in its `tmp/`. |
| Data | `~/projects/<project>/data/YYYY-MM-DD-slug/` | Copies of data and promoted results. Read-only, README required. |
| Environments | `~/projects/<project>/env/` | One per project (named ones in `env/<name>`), built with uv from a lock file in the project's repo, with the env's Python in `env/python`. |
| Previews | `~/projects/<project>/previews/<name>/` | What a preview service serves for this project; `previews/README.md` lists each one. See [Optional extras](11-extras.md). |
| One-offs, admin | `~/projects/admin/work/YYYY-MM-DD-slug/` | Tidy-ups, audits, support cases. |
| Documents | OneDrive, in a documented folder structure | Papers, grants, talks, PDFs, reviews. For example `research/{grants,presentations,projects,reference}`, `teaching/`, `supervision/`. Results and figures copied here get a README beside them (see below). |
| Notes, to-do | OneDrive `notes/` (an Obsidian vault) | See [Notes vault](07-notes-vault.md). |
| Temporary | The work folder's `tmp/`, or the session scratchpad; caches in `~/.cache` (on a cluster, its temp space) | Nothing may depend on it: no envs, no results, no notes. `finish-work` deletes the work folder's `tmp/`. |

There is no top-level work, scratch or outbox folder. Something waiting for a backup that isn't available yet (RDM down, say) waits where it is, with `backup: pending: <where>` in its README. Decisions and status live in the file they govern: a repo's `CONTRIBUTING.md` or `CLAUDE.md`, the project README, the machine docs, the notes vault's to-do list; a brief lives in the work folder it is for.

On Bunya the same shape lives under scratch: `$SCR/projects/<project>/{data,work,env}`. See [Bunya](04-bunya.md).

## The project shape

```
~/projects/<project>/
  README.md               what the project is, its status, permissions (research data only), repos and decisions
  work/YYYY-MM-DD-slug/   one piece of work; README required
    tmp/                  its temporary files; deleted when the work finishes
  data/YYYY-MM-DD-slug/   copies of data and promoted results; read-only; README required
  env/                    the project's Python environment, if it has one
  previews/               optional: what preview services serve for this project
    README.md             one row per preview: name, service, port, URL path
    <name>/               the built pages, nothing else
```

`~/projects` holds only project folders (and a README if you like). Code stays in `~/code`; a project lists the repos it uses in its README instead of holding them.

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

**Data permissions:** what may happen to a project's data (what Claude may see, who it may be shared with, what may go online or be published) is set by its answers to the questions in [Data permissions](12-data-permissions.md). A `permissions:` line belongs only on the README of a folder that holds research data (a dataset, or results derived from one), usually the project's: it names a preset (`open access`, `derived only`, `group only`, `ethics-approved patient data`, or `ask` while it is undecided), then any answers that differ. A work or data folder needs its own `permissions:` only when it differs. A project with no research data (a talk, a grant application, admin notes) has no line; a `data/` folder always has one, its own or its project's. There is no file-permission management: personal folders (home, user scratch, your own machines) need nothing, and anything in a group folder is open to the group. The one rule is about placement: Data the group may not see (Q3 isn't `yes`) stays out of group folders (shared project space), unless it sits in a folder there that only its owner can open, set once by hand for that data. `check-layout.sh` reports such a folder in a root listed in `GROUP_ROOTS` as `not-for-group`, and a `data/` folder with no line as `no-permissions`; a missing line elsewhere is not a finding.

## Project README

Recommended for every project, because its `permissions:` line covers everything inside.

- Required: `purpose`, `status`; `permissions` when the project holds research data.
- Optional: `owner`, `updated`, and `repos`: the repos in `~/code` the project uses, comma-separated (`repos: repo-a, repo-b`), so a session starting in the project knows which code it touches.
- The text below the header holds the project's lasting decisions (what was chosen and why, rules for its data) and its current state. Rewrite it to describe now; history is in git, the work folders and their READMEs.

## work/

One folder per piece of work: a run, a bug hunt, an analysis. A long campaign is one long-lived folder.

- Write the README first, from [`templates/work-README.md`](../templates/work-README.md).
- One piece of work keeps one folder. Coming back to it later, carry on in that folder (and update `updated:`) instead of starting a copy.
- No old copies: when a newer version exists, delete the older copy of data, code, drafts or figures. Keep the final version, the code (in git) and the inputs. Results of an experiment are outcomes, not old copies: keep those, small.
- Required: `goal`, `status`, `updated`, `kind`. Once a consequential piece of work is `done`, `backup` is required too.
- Optional: `inputs`, `code` (repo@commit), `outputs`, `owner` (so others leave it alone), `permissions`.
- `claude`: which Claude account and chat is working here now, so a person with several accounts or chats knows where to pick the work up. Set it when a chat starts the work or takes it over, never on every edit: `claude-whoami` (in `guards/`) prints the account and session; add the chat's title in quotes when the chat can see it (a remote session's `get_session` tool gives it). Each change also gets a dated line in a `## Sessions` list at the end of the README (started, took over from, handed over to), so the history stays readable. Agents a chat starts work under that chat's line; they don't change it.
- `kind` is one of two:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder, back it up (RDM, OneDrive or GitHub), and record where in both READMEs.
  - **throwaway**: bug hunts, test runs. When it ends, keep the README, numbers and figures and delete the bulk data.

There are no "keep" or "delete" fields. Deleting what is no longer needed is the default once the important parts are backed up or archived; the `finish-work` skill does it.

A work folder that produces results anyone may need again has a `run.sh` that reproduces them in one command: it runs the scripts, submits the cluster jobs and executes any notebook from start to end, and writes job IDs and the code commit to `logs/`. Notebooks are fine for exploring and for figures; `run.sh` is what makes the folder rerunnable, and agents can run and check it easily.

## data/

Untouched copies of external data, and results promoted from `work/`.

- Make it read-only straight after copying: `chmod -R a-w <dir>`. This guards against accidental edits; the check lists a writable one as minor.
- README from [`templates/data-README.md`](../templates/data-README.md). Required: `what`, `source`, `manifest` (file list and checksums, or the manifest file's name), `backup` (or "not needed: copy of <source>"), `updated`. Optional: `by`, `changed` (only if it changed since it was copied), `permissions`.
- Shared data lives in one project's `data/`; other projects refer to it by path. Never keep a second copy.

## Where Claude may write

The rules are in [`RULES.md`](../RULES.md) ("Where Claude may write"), loaded in every session. The reasoning behind them:

- Only the person keeps things outside the layout. Anything else loose was left by a session, and a later session can't tell what it is, so the check reports it as serious.
- A task needs a work folder as soon as it writes a file anyone may want after the session ends: a script, a result, a figure, an edited or converted document, a log worth reading. That includes quick one-off requests, which are the ones most often left lying around. An answer in the chat, or files needed only while the task runs, need no folder.
- Tools often write beside their input or in the current folder by default. So inputs from elsewhere (a download, an attachment, a path the person names) are copied into the layout first, and every output path is set explicitly.
- The person's own places (home, Downloads, Desktop, anything in `OWNER_KEEPS`) are theirs to tidy. Claude may suggest a tidy there and never moves anything on its own initiative.
- The `guard-writes` hook ([`settings/`](../settings/README.md)) enforces this: a write elsewhere shows the person a permission prompt with the reason, and only the person can approve it.

**Temporary files.** Small ones go in the session scratchpad (Claude Code gives each session one). Larger ones, or ones that must outlive the session, go in the work folder's `tmp/`. Nothing may depend on `tmp/`: no code, no envs, no results and no notes. `finish-work` deletes it, and the check lists a `tmp/` left in finished work. Tool caches go in `~/.cache`.

**Results for people to open.** Results or figures copied to a documents folder (OneDrive or similar) get a `README.md` in that folder, written at the moment of copying, from [`templates/results-README.md`](../templates/results-README.md): the question, the answer in plain words, how it was made, the key numbers, the limits, what each file is, and where the work folder and its `run.sh` are. These copies are what people open later, away from the work folder, so they must make sense on their own.

## Moving things

Moving means fixing every reference in the same step (`RULES.md`, "Moving and deleting"). Before a move, find what names the path:

- running processes (`/proc/*/cwd`, `/proc/*/fd`), services and timers (`systemctl --user show -p ExecStart -p WorkingDirectory`), cron, scheduled Claude tasks, and on a cluster every running and pending job;
- scripts, configs, READMEs, `CLAUDE.md` files and memory (`grep -r` for the path, and for any variable that holds it);
- symlinks into or out of it;
- Python environments: venvs store absolute paths, and an editable install leaves the source path in `.pth`, `__editable__*finder.py` and `direct_url.json` files. Rebuild the env from its lock file rather than moving it, and reinstall editable packages from their new path.

Fix them all, then move. If something can't be fixed now, leave the item where it is and note why in its README.

## Code branches

A branch records what it is for in git itself, so any later session can pick it up:

- It starts with an empty commit whose message is `Goal: <one line>`, then at most a scope line and `Started by: <claude-whoami output>, "<chat title>"`. [`branches/branch-start`](../branches/branch-start) makes the branch (as a worktree in `WORKTREES_DIR` if you use worktrees) and writes that commit; `--pr` also opens a draft pull request with the goal as its body.
- When work pauses: one empty commit, `Status: <done | next: ... | blocked: ...>`.
- Before picking up a branch, read them: `git log --format=%B main..<branch>`. [`branches/branch-status`](../branches/branch-status) lists every unmerged branch under `~/code` with its goal, latest status and last commit date, and flags branches with no goal.
- No progress or handover notes in the branch: those belong in the work folder. Documents of decisions the repo needs (a design note, the figures behind a choice) are fine. A squash merge folds the empty commits away.

## Checking it

[`layout/check-layout.sh`](../layout/check-layout.sh) is read-only. It sorts what it finds into two groups:

- **serious**: a folder with no README (a project, work or data folder), a `data/` folder with no `permissions:` line (its own or its project's), a folder in a group root (`GROUP_ROOTS`) whose line doesn't allow sharing in the group (`not-for-group`), consequential work marked done with no backup, a missing root, and anything loose, links included: at the top of a root (anything but project folders and a README), inside a project (anything but `data/`, `work/`, `env/`, `previews/` and the README), in a project's `previews/` (anything but one folder per preview and the README), at the top of another folder listed in `TOP_CHECKS` (such as `$SCR` on a cluster), at the top of home (`HOME_ROOT`, `HOME_ALLOWED`; dot items aren't checked), or in a code folder that isn't a git repo (`CODE_ROOTS`, `CODE_ALLOWED`, default `.worktrees CLAUDE.md README.md`);
- **minor**: a writable `data/` folder, finished work whose backup is `pending`, a broken link anywhere in a project, empty or placeholder (`<...>`) fields, a README with no front matter, unknown status or kind words, a `permissions:` line that doesn't start with a preset or `ask`, bad folder names, envs inside work folders (they belong in `env/`), a `tmp/` left in done or abandoned work, a `previews/` with no README, a README in the old format, and settings that are no longer read.

There are no exceptions besides `OWNER_KEEPS`: the full paths the person keeps outside the layout on purpose, which the check never reports. Only the person adds to it. An old folder that scripts still use is not an exception: fix the scripts, then move it.

`backup: pending: <where>` labels finished work whose backup waits on something (RDM down, a collection not yet approved). The check lists it as minor (`backup-pending`) so the serious count stays something a session can act on; update `backup:` once the copy is made and verified.

Links: a working link inside a project's folders (a work folder pointing at shared data, say) is a reference by path and is fine. A link at the old path of something moved is not (see Moving things), and a broken link is deleted.

`check-layout.sh --serious` lists only the serious ones, and `--count` prints just their number. I show that number in the session-start health line (`guards/vm-health --hook`) on every machine that runs Claude, so serious problems get noticed. A machine with no config says so in that line instead of staying silent. Minor ones get fixed in batches during a weekly tidy-up (`tidy-check` skill).

Settings live in `~/.config/work-layout/`: the first of `<host>.conf` (from `hostname -s`), `<slurm cluster>.conf` and `default.conf`. Start from [`layout/example.conf`](../layout/example.conf); on Bunya use [`layout/bunya.conf`](../layout/bunya.conf) as `default.conf`, since the check runs on a compute node whose name changes. The same file holds `WRITE_ALLOWED`, the places the `guard-writes` hook lets Claude write, so the check and the hook can't disagree. Only the person edits it.

## Migrating

Nothing has to move on day one. Start new work in the new layout, and move old folders as each piece of work finishes, fixing what refers to them as you go.

READMEs written in the earlier format (`Goal: ...` lines under the title) still count, and are listed as `old-format`. [`layout/migrate-readmes`](../layout/migrate-readmes) converts them: run it on a root to see what would change, then with `--apply`.

**If you set up before 15 December 2026**, these changed:

1. **Rules moved into [`RULES.md`](../RULES.md).** Your machine file imports it (`@~/code/how-i-ai/RULES.md`); your own files keep only facts. Delete the rule sections your machine file copied from the old `templates/CLAUDE.md` ("Layout rules", "Where Claude may write", "Memory"), and move your machine table and places into a `MY-COMPUTERS.md` from [`templates/my-computers.md`](../templates/my-computers.md). Anything you want to work differently goes under "Where I differ from how-i-ai".
2. **No exceptions.** `TOP_LEGACY` and `WRITE_EXCEPTIONS` are no longer read, and the check lists them as `old-setting`: delete them from your configs. Former exceptions now show as loose (serious) until you move them or add them to `OWNER_KEEPS`. A link at the top of a root is loose too. jsub no longer reads `~/.config/jsub/legacy`: move those job folders into work folders first.
3. **No compatibility links.** When you move something, fix what refers to it; don't leave a link at the old path. Remove the links you have once their users are fixed, and delete broken links. Working links inside work folders can stay.
4. **No handover files.** A big job is a work folder whose README holds its state, with its own `log.md` ([docs/10](10-orchestration.md)); decisions go in the file they govern. Finish your current `STATE.md`/`DECISIONS.md`/`LOG.md` by moving open items into the READMEs and docs they belong to, then delete them.
5. **Memory holds less** ([docs/09](09-memory.md)): move project facts and decisions out of memory into the project's README or repo docs.
6. **Code branches** start with a `Goal:` commit (above).

**If your layout has a `~/work` root** (the layout before 15 December 2026), these changed too:

1. **Projects move up.** `~/work/projects/<p>/` becomes `~/projects/<p>/`, and `~/work` goes. A root is now the folder of project folders: set `ROOTS=("$HOME/projects")`, put `projects` in `HOME_ALLOWED` in place of `work`, and change `WRITE_ALLOWED` to match [`layout/example.conf`](../layout/example.conf). On Bunya the root is `$SCR/projects` and the top of `$SCR` is checked with `TOP_CHECKS` ([`layout/bunya.conf`](../layout/bunya.conf)).
2. **No scratch folder.** Temporary files go in the work folder's `tmp/` (or the session scratchpad); caches in `~/.cache`. Move anything in `scratch-large/` that matters into its work folder, delete the rest. `SCRATCH_DIRS` and `TOP_ALLOWED` are no longer read and show as `old-setting`.
3. **No outbox.** An item waiting for a backup stays where it is with `backup: pending: <where>` in its README. On Bunya `$SCR/outbox/` and `$SCR/logs/` go; job logs are in their work folder's `logs/`.
4. **Previews belong to projects.** A preview's served folder moves to `~/projects/<p>/previews/<name>/`, listed in `previews/README.md`; update the service's path.
5. **Project READMEs** may list their repos (`repos:`) and hold the project's decisions, which used to live in handover files.
