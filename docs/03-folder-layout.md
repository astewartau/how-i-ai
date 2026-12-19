# Folder layout

Every kind of thing has one documented place, the same on every machine and on Bunya. This is what lets a new session understand whatever it finds, and know where something new belongs.

## Where each kind of thing goes

A **root** is a folder that holds only project folders: `~/projects` by default, and `$SCR/projects` on Bunya.

| What | Where | Notes |
|---|---|---|
| Code | `~/code/<repo>`, flat | One folder per repo or code project; every repo on GitHub. Never inside `data/` or on scratch. Worktrees in `~/code/.worktrees/`. |
| Projects | `~/projects/<project>/` | One folder per project, README first: purpose, status, data permissions (if it holds research data), the repos it uses and its lasting decisions. |
| Analyses | `~/projects/<project>/work/YYYY-MM-DD-slug/` | One folder per piece of work, README first. Its temporary files go in its `tmp/`. |
| Data | `~/projects/<project>/data/YYYY-MM-DD-slug/` | Copies of data and promoted results. Read-only, README required. |
| Environments | `~/projects/<project>/env/` | One per project (named ones in `env/<name>`), built with uv from a lock file in the project's repo, with the env's Python in `env/python`. |
| Previews | `~/projects/<project>/previews/<name>/` | What a preview service serves for this project; `previews/README.md` lists each one. See [Optional extras](11-extras.md). |
| One-offs, admin | `~/projects/admin/work/YYYY-MM-DD-slug/` | Tidy-ups, audits, support cases. |
| Documents | OneDrive, in a documented folder structure | Papers, grants, talks, PDFs, reviews. For example `research/{grants,presentations,projects,reference}`, `teaching/`, `supervision/`. Results and figures copied here get a README beside them (see below). |
| Notes, to-do | OneDrive `notes/` (an Obsidian vault) | See [Notes vault](07-notes-vault.md). |
| Temporary | The work folder's `tmp/`, or the session scratchpad; caches in `~/.cache` (on a cluster, its temp space) | Nothing may depend on it: no envs, no results, no notes. `finish-work` deletes the work folder's `tmp/`. |

Something waiting for a backup that isn't available yet (RDM down, say) waits where it is, with `backup: pending: <where>` in its README.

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

Every README in the layout starts with a short header of `key: value` lines between `---` lines, the same format as the notes vault, followed by free text. Results READMEs (below) are for people and have no header. The templates are in [`templates/`](../templates/) (read from `~/code/how-i-ai/templates/` once the repo is cloned). A header for a piece of work:

```
---
goal: find why the output map saturates on one test scan
status: done
updated: 2026-12-04
kind: throwaway
code: my-tool@1a2b3c4; scripts in scripts/
---
# 2026-12-04-map-saturation

The first stage that goes wrong is...
```

**Dates.** The date in the folder name is when the work started or the data was copied. It never changes. `updated:` is the last time anything in the folder changed, the same key as in the notes vault.

**Status**, the same words as the notes vault: `active`, `waiting` (on someone or something), `parked` (set aside for now), `done`, `abandoned`.

**Data permissions:** the README of a folder that holds research data has a `permissions:` line, usually the project's, naming what may happen to the data. What it means and how to write it: [Data permissions](12-data-permissions.md).

## Project README

Required for every project, because its `permissions:` line covers everything inside.

- The fields are in [`templates/project-README.md`](../templates/project-README.md), which marks the required ones. `repos:` lists the repos in `~/code` the project uses, so a session starting in the project knows which code it touches.
- The text below the header holds the project's lasting decisions (what was chosen and why, rules for its data) and its current state. Rewrite it to describe now; history is in git, the work folders and their READMEs.
- The project's findings, what someone starting new work on it should know first, live in the `## Findings` section of its note in the notes vault, named in `note:` ([Notes vault](07-notes-vault.md)), where the person can search them from any device and the documents folder backs them up. A finding goes there if knowing it would change what someone does next time: repeating a failed approach, choosing a method, trusting a result. `finish-work` adds them, one line each with the work folder it came from, and a line is edited or removed when later work changes it, so the section stays short. With no notes vault, they go in a `## Findings` section of the project README.

## work/

One folder per piece of work: a run, a bug hunt, an analysis. A long campaign is one long-lived folder.

- Write the README first, from [`templates/work-README.md`](../templates/work-README.md).
- One piece of work keeps one folder. Coming back to it later, carry on in that folder (and update `updated:`) instead of starting a copy.
- Its README's `## Findings` holds what the work found, negative results included; `finish-work` writes it.
- **Before finishing.** A session that learns a step another piece of work needs before it is done (rerun with a fixed commit, back up somewhere else, strip IDs before a copy) adds a line to that work README's `## Before finishing` section: the step, why, and `from:` its own `claude-whoami` line. This is the one change other sessions may make in a folder someone else owns. If the session named in `claude:` is still running, it also messages it; the README line is what lasts. `finish-work` does or answers each step and deletes the section. If that work is already done, the session does the step itself when it is small, or sets the work back to `active` with the step and says so. A step that needs the person's decision goes to them instead.
- No old copies (`RULES.md`, "Moving and deleting"); `finish-work` deletes them.
- The fields, and which are required, are in the template.
- `claude` names the account and session that last worked in the folder, so you know which chat to open to pick the work up. The template says how to set and refresh it.
- `kind` is one of two:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder, back it up (`finish-work` says where) and record where in both READMEs.
  - **throwaway**: bug hunts, test runs. When it ends, keep the README, numbers and figures and delete the bulk data.

Deleting what is no longer needed is the default once the important parts are backed up or archived; the `finish-work` skill does it.

A work folder that produces results anyone may need again has a `run.sh` that reproduces them in one command: it runs the scripts, submits the cluster jobs through `jsub` (never `sbatch`; the `submit-job` skill) and executes any notebook from start to end, and writes job IDs and the code commit to `logs/`. Notebooks are fine for exploring and for figures; `run.sh` is what makes the folder rerunnable, and agents can run and check it easily.

## env/

One environment per project, in `env/` (named ones in `env/<name>`), built with uv from a lock file in the project's repo, with the env's Python inside `env/python`. Never run `uv venv --clear` on `env/`: it deletes the Python and the named envs inside it.

## data/

Untouched copies of external data, and results promoted from `work/`.

- Make it read-only straight after copying: `chmod -R a-w <dir>`. This guards against accidental edits; the check lists a writable one as minor.
- README from [`templates/data-README.md`](../templates/data-README.md), which marks the required fields.
- Shared data lives in one project's `data/`; other projects refer to it by path. Never keep a second copy.

## Where Claude may write

The rules are in [`RULES.md`](../RULES.md) ("Where Claude may write"), loaded in every session. The reasoning behind them:

- Only the person keeps things outside the layout. Anything else loose was left by a session, and a later session can't tell what it is, so the check reports it as serious.
- A task needs a work folder as soon as it writes a file anyone may want after the session ends: a script, a result, a figure, an edited or converted document, a log worth reading. That includes quick one-off requests, which are the ones most often left lying around. An answer in the chat, or files needed only while the task runs, need no folder.
- Tools often write beside their input or in the current folder by default. So inputs from elsewhere (a download, an attachment, a path the person names) are copied into the layout first, and every output path is set explicitly.
- The person's own places (home, Downloads, Desktop, anything in `OWNER_KEEPS`) are theirs to tidy. Claude may suggest a tidy there and never moves anything on its own initiative.
- The `guard-writes` hook ([`settings/`](../settings/README.md)) enforces this: a write elsewhere shows the person a permission prompt with the reason, and only the person can approve it.

**Temporary files.** Small ones go in the session scratchpad (Claude Code gives each session one). Larger ones, or ones that must outlive the session, go in the work folder's `tmp/`. Nothing may depend on `tmp/`: no code, no envs, no results and no notes. `finish-work` deletes it, and the check lists a `tmp/` left in finished work. Tool caches go in `~/.cache` (on a cluster, its temp space).

**Results for people to open.** Results or figures copied to a documents folder (OneDrive or similar) get a `README.md` in that folder, written at the moment of copying, from [`templates/results-README.md`](../templates/results-README.md): the question, the answer in plain words, how it was made, the key numbers, the limits, what each file is, and where the work folder and its `run.sh` are, and the data's `permissions:` line if it holds research data. These copies are what people open later, away from the work folder, so they must make sense on their own.

## Moving things

Moving means fixing every reference in the same step (`RULES.md`, "Moving and deleting"). Before a move, find what names the path:

- running processes (`/proc/*/cwd`, `/proc/*/fd`), services and timers (`systemctl --user show -p ExecStart -p WorkingDirectory`), cron, scheduled Claude tasks, and on a cluster every running and pending job (how to find them, including paths in sourced scripts: the Bunya guide, "Before deleting or moving anything");
- scripts, configs, READMEs, `CLAUDE.md` files and memory (`grep -r` for the path, and for any variable that holds it);
- symlinks into or out of it;
- Python environments: venvs store absolute paths, and an editable install leaves the source path in `.pth`, `__editable__*finder.py` and `direct_url.json` files. Rebuild the env from its lock file rather than moving it, and reinstall editable packages from their new path.

Fix them all, then move. If something can't be fixed now, leave the item where it is and note why in its README.

## Code branches

A branch records what it is for in git itself, so any later session can pick it up:

- It starts with an empty commit whose message is `Goal: <one line>`, then at most a scope line and `Started by: <account> account (<email>) · "<session title>" · <date>` (the `claude-whoami` line). [`branches/branch-start`](../branches/branch-start) makes the branch from the default branch (as a worktree `<repo>--<branch>` in `WORKTREES_DIR` if you use worktrees, with its build folders such as `target/` seeded from the main checkout by [`branches/seed-target`](../branches/seed-target)) and writes that commit; `--title "<session title>"` fills in the title. The `Started by:` line names the Claude account and its email, and it stays in the repo's history; that is fine, in public repos too. The branch tracks nothing until `--pr` pushes it and opens a draft pull request with the goal as its body. To pick up an existing branch, run `seed-target` after a plain `git worktree add`. A repo can be named instead of given as a path: `branch-start` looks for it in the code folders (`CODE_ROOTS` in the layout config).
- When work pauses: one empty commit, `Status: <done | next: ... | blocked: ...>`.
- Before picking up a branch, read them: `git log --format=%B <default>..<branch>` (`<default>` is the repo's default branch). [`branches/branch-status`](../branches/branch-status) lists every unmerged branch in the code folders (`CODE_ROOTS`, or folders given to it) with its goal, latest status and last commit date, and flags branches with no goal.
- No progress notes in the branch: those belong in the work folder. Documents of decisions the repo needs (a design note, the figures behind a choice) are fine. A squash merge folds the empty commits away.

## Checking it

[`layout/check-layout.sh`](../layout/check-layout.sh) is read-only. It sorts what it finds into two groups:

- **serious**: something a later session can't make sense of, or data in a place it may not be. A folder with no README, data with no `permissions:` line, data the group may not see in a group root, in a folder still open to the group, finished consequential work with no backup, a missing root, and anything loose (links included) where only the layout belongs: at the top of a root, a project, its `work/`, `data/` or `previews/`, a code folder, home or another `TOP_CHECKS` folder.
- **minor**: untidiness that doesn't stop a session understanding what it finds, such as a writable `data/` folder, a blank field or a `tmp/` left in finished work.

The script's header and its `SERIOUS` list name every kind of finding; the [`tidy-check`](../templates/skills/tidy-check/SKILL.md) skill says how to fix each one.

What the check looks at comes from the config:

- `ROOTS`: the roots, each checked down to its projects' work and data folders. `GROUP_ROOTS`: roots in a folder the group shares, where data the group may not see has its folder closed to the group (`open-to-group`).
- `TOP_CHECKS`: other folders whose top is checked, each `"DIR|what may sit there[|dirs|repos|nodots]"`; options combine (`DIR|allowed|repos|nodots`). Home is one of them, usually with `nodots` so dot items aren't checked, and its loose items are reported as `loose-home`; elsewhere (such as `$SCR` on a cluster) they are `loose-top`.
- `CODE_ROOTS`: code folders, which hold folders (repos and other code) and `CODE_ALLOWED` (default `.worktrees CLAUDE.md README.md`); a file at the top is loose.

There are no exceptions besides `OWNER_KEEPS`: a list (array) of the full paths the person keeps outside the layout on purpose, which the check never reports. Only the person adds to it.

`backup: pending: <where>` labels finished work whose backup waits on something (RDM down, a collection not yet approved). The check lists it as minor (`backup-pending`) so the serious count stays something a session can act on; update `backup:` once the copy is made and verified.

Links: a working link inside a project's folders (a work folder pointing at shared data, say) is a reference by path and is fine. A link at the old path of something moved is not (see Moving things), and a broken link is deleted.

`check-layout.sh --serious` lists only the serious ones, and `--count` prints just their number. I show that number in the session-start health line (`guards/vm-health --hook`) on every machine that runs Claude, so serious problems get noticed. A machine with no config says so in that line instead of staying silent. Minor ones get fixed in batches during a weekly tidy-up (`tidy-check` skill).

Settings live in `~/.config/work-layout/`: the first of `<host>.conf` (from `hostname -s`), `<slurm cluster>.conf` and `default.conf`. Start from [`layout/example.conf`](../layout/example.conf); on Bunya use [`layout/bunya.conf`](../layout/bunya.conf) as `default.conf`, since the check runs on a compute node whose name changes. The same file holds `WRITE_ALLOWED`, so the check and the `guard-writes` hook can't disagree: the hook allows the layout folders of every root in `ROOTS` and `GROUP_ROOTS` by itself, and `WRITE_ALLOWED` lists only the extra places (code, notes vault, documents). Every script reads the file through `layout/layout-conf`. Only the person edits it.
