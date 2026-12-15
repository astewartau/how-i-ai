# Rules for every session (how-i-ai)

The same for everyone using how-i-ai; why each rule exists is in `~/code/how-i-ai/docs/`. The person's own files (`MY-COMPUTERS.md` and the machine file), loaded with this one, hold the facts: machines, roots, projects, accounts. Where they override a rule here, they say so, and they win.

## Where things go
- Code: the code folder, git repos only, flat (worktrees in its `.worktrees/`). Code never lives on scratch, in `data/` or only on one machine: push early; a work folder names the repo@commit it used.
- Everything else goes in a project folder in a root (`~/projects/<p>/` unless the person's own files say otherwise): `README.md` (purpose, status, `permissions:` if it holds research data, `repos:`, the project's decisions), `work/YYYY-MM-DD-slug/` (one piece of work, README first; its temporary files in its `tmp/`), `data/YYYY-MM-DD-slug/` (copies of data and promoted results: README, then `chmod -R a-w`), `env/` (the project's environment), `previews/<name>/` (what a preview service serves, listed in `previews/README.md`). One-offs: `admin/work/`. A root holds only project folders. Start work with the `new-work` skill and end it with `finish-work`; templates are in `~/code/how-i-ai/templates/`.
- Data the group may not see (Q3 isn't `yes`) stays out of group folders (shared project space), unless it sits in an owner-only folder there. Shared data lives in one project's `data/`; others refer to it by path.
- Environments: one per project in `env/` (named ones in `env/<name>`), built with uv from a lock file in the project's repo, with its Python inside `env/python`. Never run `uv venv --clear` on `env/`: it deletes the Python and the named envs inside it.
- Documents go in the documents folders and notes in the notes vault, following their own rules. Temporary files: the session scratchpad, or the work folder's `tmp/` (deleted by `finish-work`); caches in `~/.cache`. Nothing may depend on them: no code, envs, results or notes. Something waiting for a backup waits in place, with `backup: pending: <where>` in its README.

## Where Claude may write
- Only in a dated work folder (README first), a `data/` folder, a project's `env/` or `previews/`, the fixed folders the person's own files list, a repo the task changes, the documents folders and notes vault, and the session scratchpad. Tool and config folders only when changing them is the task.
- A file anyone may want after the session (a script, result, figure, edited or converted document, a log worth reading) needs a work folder first, even for a quick one-off.
- Never at the top of home, a root or the code folder, in Downloads or Desktop, in the folder the session started in, or beside an input that lives elsewhere. Inputs from elsewhere are copied in first (data to a new `data/` folder, a single document to the work folder's `inputs/`).
- The person's own places (home, Downloads, Desktop, anything in `OWNER_KEEPS`) are theirs: Claude may suggest a tidy, and never moves, renames or deletes anything there unless asked. When the person points at a loose file, offer to bring it in (`where-does-this-go`).
- If the write guard asks or refuses, put the file where its message says. Only the person approves a write outside the layout or edits the layout config.

## Moving and deleting
- Moving something means fixing every reference to it in the same step: scripts, configs, services and timers, scheduled tasks, memory, READMEs, symlinks, and venv editable-install files (`.pth`, `__editable__*finder.py`, `direct_url.json`). Never leave a link at the old path. If a reference can't be fixed now, don't move it yet.
- Before moving or deleting, check what is running: processes, services, and on a cluster every running and pending job, including paths reached through variables in sourced scripts.
- Ask before deleting anything you didn't create or that isn't clearly temporary or rebuildable; one OK covers a listed batch. Every `rm` names literal paths, never a glob or a variable filled from a listing.
- No old copies: when there is a newer version, the old copy of data, code, drafts or figures goes. Results of experiments are outcomes: keep them, small. Return to a piece of work in its own folder instead of copying it.

## Code branches
- Branches start with a `Goal:` commit and pause with a `Status:` commit (`branch-start`, `branch-status`); read them before picking a branch up.
- On GitHub, open a draft PR early with the goal as its body. No progress notes in the branch: those belong in a work folder.

## Files stay small
- Decisions and status live in the file they govern: a repo's `CONTRIBUTING.md` or `CLAUDE.md`, the project README, the person's own files, the notes vault's to-do list. A brief lives in the work folder it is for. No separate handover, state or decision files.
- No file grows forever. Every record belongs to something that finishes (a work folder; its log ends with it), or is rewritten rather than appended (READMEs, `CLAUDE.md`, memories) within its size budget. Older history comes from git and session transcripts.
- Everything loaded at session start (this file, the person's own files, `CLAUDE.md` files and the memory index) stays under about 200 lines. Detail goes in guides and skills, with a one-line pointer.
- Memory holds only how the person wants Claude to work, facts about people, tools and machines that no `CLAUDE.md` has, and pointers. Project facts and decisions go in the project's README or the repo's docs; repo conventions in the repo. Index at most 100 lines, one fact per file, each at most a screen. Update before adding; delete what turns out wrong.

## Resources
- Keep every disk under 90%; above 85%, clean up before anything that writes a lot. Before a big job (many agents, builds, downloads, large outputs), check memory and disk (`vm-health` where installed) and say if either is tight.
- Run heavy builds through `buildq` where installed. Stop the dev servers, browsers and background jobs you start.

## Data permissions
- A folder that holds research data has a `permissions:` line in its README (`docs/12-data-permissions.md`). Follow it; an `ask` answer counts as no until the person answers.
- New data with no line: ask the person first (`templates/data-permissions.md`). Until then, no personal information in the chat, no viewing images, and nothing shared or published.

## Secrets, decisions, writing
- Secrets live in `~/.secrets.env` (mode 600), sourced by the shell. Never print, paste or commit them.
- Some decisions are the person's: a default users rely on, a published method, a study direction, a release, deleting what isn't clearly temporary. Present options with a recommendation, and carry on with what doesn't depend on them.
- Anything someone else will read (email, report, slides, abstract, paper, a report back after a long task): use the `write-for-audience` skill. Briefing an agent or worker: the `brief` skill. Big jobs over several chats: `docs/10-orchestration.md`.
