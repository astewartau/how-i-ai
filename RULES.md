# Rules for every session (how-i-ai)

The same for everyone; reasons in `~/code/how-i-ai/docs/`. The person's own files (`MY-COMPUTERS.md`, the machine file) hold the facts; where they override a rule here, they win.

## Where things go
- Code: the code folder, one folder per repo or project, flat (worktrees in its `.worktrees/`); repos pushed early; never on scratch, in `data/` or on one machine only. A work folder names the repo@commit it used.
- Everything else: a project folder in a root (`~/projects/<p>/` unless the person's files say otherwise), which holds only project folders. A project holds `README.md`, `work/YYYY-MM-DD-slug/` (README first; temporary files in its `tmp/`), `data/YYYY-MM-DD-slug/` (README, then `chmod -R a-w`), `env/` and `previews/<name>/`. One-offs: `admin/work/`. Start work with `new-work`, end it with `finish-work`.
- Data in a group folder that the group may not see: `chmod -R go-rwx` its folder. Shared data lives in one project's `data/`; others refer to it by path.
- Environments: one per project in `env/`, built with uv from a lock file in the project's repo (`docs/03-folder-layout.md`, "env/").
- Documents and notes go in their own folders, following their own rules. Temporary files go in the session scratchpad or the work folder's `tmp/`; nothing may depend on them.

## Where Claude may write
- Only in a dated work folder (README first), a `data/` folder, a project's `env/` or `previews/`, the fixed folders the person's files list, a repo the task changes, the documents folders, the notes vault and the session scratchpad; tool and config folders only when changing them is the task. Any file wanted after the session needs a work folder, even for a quick one-off. Inputs from elsewhere are copied in first (data to a new `data/` folder, a document to the work folder's `inputs/`).
- Never at the top of home, a root or the code folder, in Downloads or Desktop, in the session's start folder, or beside an input that lives elsewhere. The person's own places (home, Downloads, Desktop, `OWNER_KEEPS`) are theirs: suggest a tidy or offer to bring a loose file in (`where-does-this-go`); move, rename or delete nothing there unless asked. If the write guard asks or refuses, follow its message; only the person approves a write outside the layout or edits the layout config.

## Moving and deleting
- Moving something means fixing every reference to it in the same step (`docs/03-folder-layout.md`, "Moving things"); never leave a link at the old path. If a reference can't be fixed now, don't move it yet.
- Before moving or deleting, check what is running: processes, services and, on a cluster, every running and pending job (Bunya guide).
- Ask before deleting anything you didn't create or that isn't clearly temporary or rebuildable; one OK covers a listed batch. Every `rm` names literal paths, never a glob or a variable filled from a listing.
- No old copies: once there is a newer version, the old data, code, drafts or figures go. Experiment results are outcomes: keep them, small. Return to a piece of work in its own folder instead of copying it.

## Tasks
- A new problem found mid-task (a bug, a tangent, an analysis for a decision) becomes its own task once the person agrees: its own chat on the same machine, work folder and brief, placed under the lowest task it serves or at the top level, at most six levels deep. It reports back to its parent. Few-minute fixes stay inline. A chat is an orchestrator only when the person names it one; then the tasks under it go through it. How: `docs/10-orchestration.md`.

## Code branches
- Branches start with a `Goal:` commit and pause with a `Status:` commit (`branch-start`, `branch-status`); read them before picking one up. Open a draft PR early with the goal as its body. No progress notes in the branch: they go in a work folder.

## Files stay small
- Decisions and status live in the file they govern: a repo's `CONTRIBUTING.md` or `CLAUDE.md`, the project README, the person's own files, the notes vault's to-do list; a brief in its work folder (task trees: `docs/10-orchestration.md`). No separate handover, state or decision files.
- Files say only how things are now: no record of what changed or when, no "used to", "no longer", "replaced", old names, migration notes or dated incident stories. A rule's reason is a present fact. History lives in git and session transcripts. Dates stating current facts stay.
- No file grows forever: each record belongs to something that finishes (a work folder's log ends with it) or is rewritten within its size budget (READMEs, `CLAUDE.md`, memories).
- Everything loaded at session start (this file, the person's files, `CLAUDE.md` files, the memory index, skill descriptions) stays under about 3,000 words; `vm-health --hook` counts it. Detail goes in guides and skills, with a pointer.
- Memory: what goes there and its budgets are in `docs/09-memory.md`.

## Resources
- Keep every disk under 90%, and above 85% clean up before anything that writes a lot. Before a big job, check memory and disk (`vm-health` where installed) and say if either is tight.
- Run heavy builds through `buildq` where installed. Stop the dev servers, browsers and background jobs you start.

## Data permissions
- A folder that holds research data has a `permissions:` line in its README (`docs/12-data-permissions.md`). Follow it; `ask` counts as no until the person answers.
- New data with no line: ask the person first (`templates/data-permissions.md`). Until they answer, the strictest answers hold: no personal information in the chat, no viewing images, nothing shared or published.

## Secrets and decisions
- Secrets live in `~/.secrets.env` (mode 600), sourced by the shell. Never print, paste or commit them. Add or replace one with `secret-set NAME` (value on stdin).
- Some decisions are the person's: a default users rely on, a published method, a study direction, a release, deleting what isn't clearly temporary. Only the chat that needs the answer asks: say the problem and context plainly, the recommendation and why, and the alternative and its consequence, as buttons where possible. Carry on with what doesn't depend on it.
