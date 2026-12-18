# Tasks as a tree

Every chat works on one task. While working, it often finds a new problem: a bug, a tangent, an analysis needed before a decision, a task worth doing. That problem becomes a task of its own, with its own chat, instead of being solved in the middle of the current one. The tasks form a tree, so each chat keeps one goal and a short context, and every result goes back to the task that needed it.

A big piece of work (a release across several repos, a benchmark campaign) is the same thing planned in advance: one chat at the top of a tree, which I call the **lead**, hands out pieces as child tasks. It does little of the work itself; it plans, checks results and keeps track.

## Where a new task goes

A new task goes under the task it serves, which is not always the chat that found it. Start at the current task and go up the tree; put the new task under the lowest one whose goal it helps:

- it helps the current task (a bug that blocks it): **below** it, as its child;
- it helps the current task's parent but not the current task: **next to** it, under the same parent;
- it helps a task further up: under that task;
- it helps nothing in the tree (an unrelated bug in another repo): a new **top-level** task.

Where a task goes and whether anything waits for it are separate questions. A child may block its parent ("we can't decide until this analysis is done"), or the parent may carry on with what doesn't depend on it. Tasks next to each other run in parallel.

A tree goes at most six levels deep. A task at the sixth level starts no children: it tells the person, because by then the original question has usually changed.

## Starting a task

- **The person agrees first.** The chat that found the problem suggests it in one line: what the problem is, where it would go in the tree and why, and whether it blocks anything. Nothing starts until the person says yes. For a top-level task the default is a line in the to-do list; it starts as a chat only if the person says so.
- **Small things stay inline.** A few-minute fix that doesn't pull the chat off its goal is done where it is. A task is for something that would take over the chat's attention.
- **It runs on the same machine as its parent**, in a chat of its own the person can talk to (with Remote Control, `create_session` from the parent starts it there). Agents inside a chat are for short jobs that need no talking to.
- **It has a work folder and a brief.** The chat that found the problem creates the work folder (`new-work` skill), writes the brief with the `brief` skill and saves it there as `brief.md`, starts the chat with it, and goes back to its own goal. The brief names the parent: its work folder and its chat's session ID. Code changes go on the task's own branch.
- **The parent's README lists it** under `children:`; the new task's README names its parent under `parent:` (or `top`). These two lines are the tree's only record: any chat, and the person, can walk the tree from them.

## Running a task

- **It does its own goal completely**: fixed, tested and merged, or analysed and written up, including the children the person agrees to along the way. It doesn't do its parent's work. If it finds the parent's plan is wrong, it stops and reports that.
- **Its README holds its state**: the goal, what is running, what is done, what is next, the decisions made, and what waits on the person, each with options and a recommendation. Decisions that outlast the task go in the file they govern (`RULES.md`, "Files stay small"). The README is rewritten as things change and kept to about a page, so any new chat can read it and carry on: chats end, machines restart and context runs out.
- **A task with many children keeps `log.md`** in its work folder: one dated line each time a child finishes something, gets blocked or changes the plan, for example `2026-12-14 16:20 scoring task: re-score done, results in work/2026-12-14-rescore`. Lines are only added, never edited. It ends with the task: `finish-work` keeps what matters in the README.
- **The person talks to each task in its own chat.** Decisions that are the person's (`RULES.md`, "Secrets and decisions") are asked there and listed in that task's README while they wait.
- Code branches carry their own goal and status in empty commits (`RULES.md`, "Code branches"), so a chat picking up a branch reads `git log` first. Only a few heavy builds run at once (`buildq`); each chat watches memory and disk before a big job.

## Reporting back

1. When the task is done or blocked, it writes the result in its README: what was found or fixed, where it lives (PR, commit, work folder), and anything that changes the parent's plan.
2. Its last step is one `send_message` to its parent's session saying it's done and where to look. The person approves that message, and it wakes the parent.
3. A parent checks its open children's READMEs whenever it is opened again, so a result is found even if the message was skipped.

The parent then archives the finished chat and carries on with the result.

## Who merges

Tasks never merge their own pull requests; the parent does. It merges once CI is green and the child reports it ready, after checking the branch against the repo's rules, unless the person said they will merge that one. It merges the exact commit that was reported (for example `gh pr merge N --squash --match-head-commit <sha>`), so a commit pushed afterwards can't slip in unreviewed. Once a pull request is reported ready, follow-ups go in a new one. Releases only on the person's go.

These merge rules are the way I run it; set your own in the project's README or the repo's `CONTRIBUTING.md`.

**Who is working where**: a work README's `claude:` line names the account and session that last worked in the folder ([`templates/work-README.md`](../templates/work-README.md)), so the person can see which chat to open to pick the work up.
