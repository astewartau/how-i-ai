# Tasks as a tree

Every chat works on one task. While working, it often finds a new problem: a bug, a tangent, an analysis needed before a decision, a task worth doing. That problem becomes a task of its own, with its own chat, instead of being solved in the middle of the current one. The tasks form a tree, so each chat keeps one goal and a short context, and every result goes back to the task that needed it.

By default the person talks to every chat in the tree. For a big piece of work they would rather follow from one chat (a release across several repos, a benchmark campaign), they can make that chat an orchestrator ("Orchestrator mode" below).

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
- **Only the chat that needs an answer asks for it.** A question or decision for the person is asked in the chat of the task that needs it, and listed in that task's README while it waits. Other chats never repeat, relay or list it as waiting on the person, even when they are blocked by it: they say they are waiting on that task (`waiting on:`), and the person answers each question once, where it belongs. In orchestrator mode the orchestrator is that chat for every task under it.
- **How a decision is asked.** When a piece of work is done or blocked and a decision is needed, the chat explains, in plain terms and without labels it hasn't explained, what problem the task was solving and the context the person needs to decide from the question alone. Then it gives the recommended decision and why, and the main alternative and what would follow from it. Where the chat can offer choices as buttons (`AskUserQuestion`), it does: the recommendation first, marked "(Recommended)", and one alternative, so the person can answer without typing.
- Code branches carry their own goal and status in empty commits (`RULES.md`, "Code branches"), so a chat picking up a branch reads `git log` first. Only a few heavy builds run at once (`buildq`); each chat watches memory and disk before a big job.

## Waiting on other tasks

The tree says who a task reports to; what it waits on can be any other task. A child can wait on its parent, a parent on one child, one task on another next to it. Each piece of work still stays with the task it was given to: a waiting task doesn't do the other task's step.

- **The waiting task names it.** It sets `status: waiting` and adds `waiting on:` to its README: the other task's work folder and the thing it needs, for example `waiting on: work/2026-12-18-api for the API change merged`. Then it stops.
- **The task doing the thing writes it down** in its own README when it's done ("done: API change merged, PR #12"), as it does anyway.
- **The waiting task wakes itself.** It watches the README it waits on (a `Monitor` on that file, re-armed when it expires) and sets a `send_later` check-in as a fallback. When the line appears, it removes its `waiting on:` line and carries on. No message is needed, so nothing waits for an approval.
- **No loops.** Before adding a `waiting on:` line, the task follows the chain of `waiting on:` lines from the task it would wait on. If the chain comes back to itself, nothing would ever move: it tells the person (in orchestrator mode, the orchestrator) instead of waiting.

## Reporting back

1. When the task is done or blocked, it writes the result in its README: what was found or fixed, where it lives (PR, commit, work folder), and anything that changes the parent's plan.
2. Its last step is one `send_message` to its parent's session saying it's done and where to look. The person approves that message, and it wakes the parent.
3. A parent checks its open children's READMEs whenever it is opened again, so a result is found even if the message was skipped.

The parent then archives the finished chat and carries on with the result.

## Orchestrator mode

A chat is an orchestrator only when the person says so: they name it "Orchestrator" when they start it, or tell it that it is one. Every task under it then works through it, and the person talks only to the orchestrator. It does little of the work itself; it plans, hands out pieces, checks results and keeps track.

- **Tasks below it don't ask the person.** A task that finds a new problem, or has a question, writes it in its README, sets `status: waiting` and stops. The orchestrator decides, starts or answers it, and brings to the person only what is theirs to decide (`RULES.md`, "Secrets and decisions"). Briefs say the task is in orchestrator mode.
- **Reporting back is by README alone.** A task ends by writing its result and setting `status:` to `done`, `waiting` or `blocked`; it sends no message, because a message waits for an approval in a chat nobody is watching. The orchestrator watches its tasks' README files on the machine (a `Monitor` on their `status:` lines, re-armed when it expires) and sets itself a `send_later` check-in as a fallback, so it wakes when one changes.
- **The orchestrator archives finished tasks** once it has read their results, and merges their pull requests under the rules below.

Without the word, a chat runs as in the sections above: the person talks to each chat, approves its new tasks and its report back.

## Who merges

Tasks never merge their own pull requests; the parent does. It merges once CI is green and the child reports it ready, after checking the branch against the repo's rules, unless the person said they will merge that one. It merges the exact commit that was reported (for example `gh pr merge N --squash --match-head-commit <sha>`), so a commit pushed afterwards can't slip in unreviewed. Once a pull request is reported ready, follow-ups go in a new one. Releases only on the person's go.

These merge rules are the way I run it; set your own in the project's README or the repo's `CONTRIBUTING.md`.

**Who is working where**: a work README's `claude:` line names the account and session that last worked in the folder ([`templates/work-README.md`](../templates/work-README.md)), so the person can see which chat to open to pick the work up.
