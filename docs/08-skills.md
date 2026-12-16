# Skills

A skill is a saved routine: a `SKILL.md` file with step-by-step instructions that Claude loads when a task matches its description, or when you type `/<name>`. Skills live in `~/.claude/skills/<name>/SKILL.md` (for you) or `.claude/skills/<name>/SKILL.md` (for one repo).

Procedures go in skills; facts go in the person's own files (`MY-COMPUTERS.md` and the machine file) and guides.

## Skills I use every day

These depend on my mail, calendar and notes setup, so they aren't copied here as-is:

- **"What should I do now?"** Reads recent email, the calendar and the to-do list, then recommends what to do in the time I have.
- **"Check my email."** Reads every new work email since the last check, then updates the to-do list and reports what's new.
- **Review board.** Shows results (MRI volumes, method comparisons) on one interactive web page with a viewer, where I leave notes and marks that Claude reads back.

## Examples in this repo

In [`templates/skills/`](../templates/skills/), general enough to use as they are:

| Skill | What it does |
|---|---|
| `new-work` | Starts a new piece of work: creates the dated `work/` folder and writes its README first |
| `finish-work` | Ends a piece of work: updates the README, promotes and backs up consequential results, pushes code, deletes what is no longer needed |
| `where-does-this-go` | Given a file or folder, works out where it belongs in the layout and proposes the move |
| `tidy-check` | Runs the layout check, fixes serious problems first and minor ones in batches, deleting nothing without asking |
| `brief` | A fill-in template for briefing an agent or worker session, with the standing rules in it |
| `submit-job` (UQ and lab) | Submits a cluster job through `jsub`: script in the work folder, every resource stated, log in `logs/`, temp folder set; then waits until the job has started cleanly |
| `write-for-audience` | Before writing anything for a reader (email, report, slides, abstract, paper, a report back after a long task): decide what they need instead of passing on what is in context, then check every claim and comparison |
| `bunya-login` (UQ and lab) | Logs in to Bunya: tells you the Okta number to approve, then confirms the connection |

Symlink the ones you want from your clone of this repo into `~/.claude/skills/<name>/`, so `git pull` updates them. Copy one only if you change it, and then it is yours to keep current.
