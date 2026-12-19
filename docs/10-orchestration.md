# Running big pieces of work

*Optional.* Some work is too big for one chat: a release across several repos, a benchmark campaign, a cluster-wide tidy-up. For those I use one chat as the **lead**. It does little of the work itself. It plans, hands pieces out to agents and worker chats, checks results, and keeps track.

## Kinds of chat

Every chat is one of three kinds:

- **Task**: works with the person directly on a piece of work. It may use agents, but it doesn't start or direct other chats. Most chats are this.
- **Lead** (also called orchestrator): coordinates one project or big job. It starts, briefs and archives worker chats, merges their work and brings the person's decisions to them ("Starting as lead", below).
- **Worker**: does one piece of work for a lead, from a brief, and reports to that lead.

A chat whose first message doesn't set its kind (a brief, or "you are the UKB lead") asks in its first reply, with buttons: Task first as the recommendation, then Lead, then Worker. A worker also asks which lead it reports to. It names its kind in its first report and in the session title where it can set one.

## The big job is a work folder

A big job lives where any other piece of work does: `~/projects/<p>/work/YYYY-MM-DD-slug/`, README written first (`new-work` skill). Nothing about it lives in a global file.

- **The README holds the state**: the goal, what is running, what is done, what is next, the decisions made for this job, and what waits on the person (each with options and a recommendation). It is rewritten as things change, so it always describes now, and kept to about a page.
- **`log.md` in the same folder**: one dated line each time a worker, agent or check finishes something, gets blocked or changes the plan, for example `2026-12-14 16:20 scoring worker: re-score done, results in work/2026-12-14-rescore`. Lines are only added, never edited. It belongs to this job and ends with it: `finish-work` keeps what matters in the README.
- **Pieces that are work of their own** (one worker's analysis, a cluster run) get their own work folders, named in the big job's README.
- **A worker's brief** is saved as `brief.md` in the work folder it is for (`brief` skill).
- **Decisions that outlast the job**, the lead's standing rules for a project, and the person's to-do items go in the file they govern (`RULES.md`, "Files stay small").
- **History across chats** comes from git and the session transcripts.

Any new chat can read the README and the log and carry on. That matters, because chats end, machines restart and context runs out.

## Starting as lead

A chat that starts as lead, or takes over from another, does these before its first report, even when nothing is running yet:

1. Read this page.
2. Make its work folder (`new-work`), or open the existing one: README with the state above, and `log.md`. Its first report points to the README instead of holding the state only in the chat.
3. Close the handover: set the handover folder's status to `done`, archive the old lead and any idle workers the brief names, and tell the person in one line which chats stopped.

A hold from the person ("start no work yet") stops jobs, merges, deletions and new chats. It never stops this bookkeeping: the lead's own README, log and the handover's status.

## Workers and agents

- **Worker chats**: one per project or large piece, started by the lead, each with its own context and work folder. They report back when they finish or get stuck.
- **Agents**: short jobs inside a chat (a search, a review, a build). Every brief, to a worker or an agent, is written with the `brief` skill ([`templates/skills/brief/`](../templates/skills/brief/SKILL.md)), so the standing rules travel with it: who owns the work, which folder it works in, the log line to write, push early, stay out of others' folders and jobs, never log in to the cluster.
- Code branches carry their own goal and status in empty commits (`RULES.md`, "Code branches"), so a worker picking up a branch reads `git log` first.
- Only a few heavy builds at once (`buildq`), and the lead watches memory and disk.

The next two points are one way to run it, the way I do; set your own in the project's README or the repo's `CONTRIBUTING.md`.

- **Everything goes through the lead.** Workers report to the lead and don't ask the person directly. When any chat has something waiting on the person, it lists it in the README of the job it belongs to and also sends the lead one line (what is waiting, and where), and another when it is resolved: the person follows many chats, often from a phone, and looks at the lead for what needs them. Only the lead starts worker chats; it archives a worker when its piece is done or it has gone idle, restarts one later from that piece's work folder README, and tells the person in one line when a worker starts or stops.
- **Who merges.** Workers never merge. The lead merges a pull request once CI is green and the worker reports it ready, after checking the branch against the repo's rules, unless the person said they will merge that one. It merges the exact commit that was reported (for example `gh pr merge N --squash --match-head-commit <sha>`), so a commit pushed afterwards can't slip in unreviewed. Once a pull request is reported ready, follow-ups go in a new one. Releases only on the person's go.

## What stays with the person

The person's decisions are listed in `RULES.md` ("Secrets and decisions"). In a big job, the lead lists each one in the job's README while it waits.

## How a decision is asked

The person decides from the question alone, often on a phone, without the files open.

- Only the chat whose task needs the answer asks. Others don't repeat or list it.
- For each decision, say in plain words what the thing is and what it does today, then the recommendation and why, then one alternative and what it costs.
- No labels from the code or the plan (a variable name, a step letter) unless the question explains them first.
- Ask with the interface's question buttons where it has them (`AskUserQuestion` in Claude Code): the recommendation first, marked "(Recommended)", then the alternative.

**Who is working where**: a work README's `claude:` line names the account and session that last worked in the folder ([`templates/work-README.md`](../templates/work-README.md)), so the person can see which chat to open to pick the work up.
