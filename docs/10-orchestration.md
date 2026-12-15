# Running big pieces of work

*Optional.* Some work is too big for one chat: a release across several repos, a benchmark campaign, a cluster-wide tidy-up. For those I use one chat as the **lead**. It does little of the work itself. It plans, hands pieces out to agents and worker chats, checks results, and keeps track.

## The big job is a work folder

A big job lives where any other piece of work does: `~/projects/<p>/work/YYYY-MM-DD-slug/`, README written first (`new-work` skill). Nothing about it lives in a global file or a separate handovers folder.

- **The README holds the state**: the goal, what is running, what is done, what is next, the decisions made for this job (with their dates), and what waits on the person (each with options and a recommendation). It is rewritten as things change, so it always describes now, and kept to about a page.
- **`log.md` in the same folder**: one dated line each time a worker, agent or check finishes something, gets blocked or changes the plan, for example `2026-12-14 16:20 scoring worker: re-score done, results in work/2026-12-14-rescore`. Lines are only added, never edited. It belongs to this job and ends with it: `finish-work` keeps what matters in the README.
- **Pieces that are work of their own** (one worker's analysis, a cluster run) get their own work folders, named in the big job's README.
- **Decisions that outlast the job** go where they apply: the repo's docs or `CONTRIBUTING.md`, the project's README, a `CLAUDE.md`. Not in a decisions file that grows forever.
- **History across chats** comes from git, the session transcripts, and each work README's `## Sessions` list.

**Where the rest lives:**

| What | Where |
|---|---|
| The job's state, what waits on the person | the big job's work README |
| The lead's standing rules for a project (how it merges, what it may decide alone) | the project's README, or the repo's `CONTRIBUTING.md` or `CLAUDE.md` |
| Rules for a machine (services, guards, what never connects) | the person's machine file |
| The person's own to-do items that come out of the job | the notes vault's to-do list |
| A worker's brief | `brief.md` in the work folder it is for |

Any new chat can read the README and the log and carry on. That matters, because chats end, machines restart and context runs out.

## Workers and agents

- **Worker chats**: one per project or large piece, started by the lead, each with its own context and work folder. They report back when they finish or get stuck.
- **Agents**: short jobs inside a chat (a search, a review, a build). Every brief, to a worker or an agent, is written with the `brief` skill ([`templates/skills/brief/`](../templates/skills/brief/SKILL.md)), so the standing rules travel with it: who owns the work, which folder it works in, the log line to write, push early, stay out of others' folders and jobs, never log in to the cluster.
- Code branches carry their own goal and status in empty commits (`RULES.md`, "Code branches"), so a worker picking up a branch reads `git log` first.
- **Everything goes through the lead.** Workers report to the lead and don't ask the person directly. When any chat has something waiting on the person, it lists it in the README of the job it belongs to and also sends the lead one line (what is waiting, and where), and another when it is resolved: the person follows many chats, often from a phone, and looks at the lead for what needs them. Only the lead starts worker chats; it archives a worker when its piece is done or it has gone idle, restarts one later from that piece's work folder README, and tells the person in one line when a worker starts or stops.
- **Who merges.** Workers never merge. The lead merges a pull request once CI is green and the worker reports it ready, after checking the branch against the repo's rules, unless the person said they will merge that one. It merges the exact commit that was reported (for example `gh pr merge N --squash --match-head-commit <sha>`), so a commit pushed afterwards can't slip in unreviewed. Once a pull request is reported ready, follow-ups go in a new one. Releases only on the person's go.
- Only a few heavy builds at once (`buildq`), and the lead watches memory and disk.

## What stays with the person

Some decisions aren't the lead's to make: changing a default users rely on, changing a published method, a study direction, a release, deleting anything that isn't clearly temporary. These go to the person as options with a recommendation, are listed in the big job's README, and work carries on with whatever doesn't depend on them.

**Who is working where.** With several Claude accounts or chats, every work folder's README says which one is working there now (`claude:`, from `claude-whoami`, plus the chat's title) and keeps a dated `## Sessions` list of who started, took over and handed over. A handover updates both, so the person can see which account and chat to open to pick the work up.

## Before 15 December 2026

This page used to recommend three fixed files for the lead (`STATE.md`, `DECISIONS.md`, `LOG.md`). They grew without end and mixed every job together. To move off them: give each open item a home (its work folder's README, a project README, a repo doc, the to-do list), then delete them and the folder that held them. Scheduled tasks that updated those files change too: a recurring check writes its result into its own work folder (for example the last layout-check result, which the next run compares against) and reports only what changed.
