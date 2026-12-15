# Running big pieces of work

Some work is too big for one session: a release across several repos, a benchmark campaign, a cluster-wide tidy-up. For those I use one chat as the **orchestrator**. It does little of the work itself. It plans, hands pieces out, checks results, and keeps track.

## Three files

The orchestrator keeps three files in a fixed place (mine are in `~/work/handovers/`):

- **`STATE.md`**: what is running, what is done, what is next. At most a page. It is rewritten each time, so it always describes now. A check that finds nothing new writes nothing.
- **`DECISIONS.md`**: things waiting on me, each with the options and a recommendation, and decisions I have made with their date. Kept to about 40 entries; finished ones move to an archive folder.

- **`LOG.md`**: one dated line each time a worker, agent or check finishes something, gets blocked or changes a plan: `2026-12-14 16:20 ukb worker: re-score done, results in projects/ukb/work/...`. Lines are only ever added, never edited; past months move to the archive folder. `STATE.md` is rebuilt from it, so a rewrite can't silently drop anything.

Any new session can read these files and carry on. That matters, because sessions end, machines restart and context runs out.

## Workers and agents

- **Worker sessions**: one per project, started by the orchestrator, each with its own context. They report back when they finish or get stuck.
- **Agents**: short jobs inside a session (a search, a review, a build). Every brief, to a worker or an agent, is written with the `brief` skill ([`templates/skills/brief/`](../templates/skills/brief/SKILL.md)), so the standing rules travel with it: who owns the work, which folder it works in, push early, stay out of others' folders and jobs, never log in to the cluster.
- Only a few heavy builds at once (`buildq`), and the orchestrator watches memory and disk.

## What stays with me

Some decisions aren't the orchestrator's to make: changing a default users rely on, changing a published method, a study direction, a release, deleting anything that isn't clearly temporary. These come to me as options with a recommendation, go into `DECISIONS.md`, and work carries on with whatever doesn't depend on them.

**Who is working where.** With several Claude accounts or chats, every work folder's README says which one is working there now (`claude:`, from `claude-whoami`, plus the chat's title) and keeps a dated `## Sessions` list of who started, took over and handed over. A handover updates both, so a person can see which account and chat to open to pick the work up.
