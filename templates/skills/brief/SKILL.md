---
name: brief
description: Use whenever you hand work to an agent or start a task's chat: writes the brief, so the standing rules travel with the task.
---

# Brief for an agent or a task's chat

Fill in this template and send it as the brief. Leave out a line only if it can't apply. The agent knows only what the brief says.

```
Goal: <what to do and why, in two or three lines>
Owner: <who owns this work: the session or person the agent reports to; others leave its folders alone>
Parent: <for a task in a tree: the parent's work folder and session ID, this task's level (top level is 1), and "orchestrator mode" if the parent is an orchestrator>
Work folder: <~/projects/<p>/work/YYYY-MM-DD-slug/ (create it with the new-work skill if it doesn't exist)>
Repos: <repo, branch or worktree to use; for a new branch, its name>
Inputs: <data folders, files, issues, PRs to read first>
Done or ruled out: <what has been tried, what is already known, so it isn't repeated>
Scope: <what is in; what is out; files or folders not to touch>
Stop and report if: <the conditions to come back instead of carrying on, e.g. a decision that is the person's, a failing test you can't explain>

Standing rules:
- Leave every README's `claude:` line as it is.
- Write only in the work folder above (temporary files in its `tmp/`), the repo you are changing, or your session scratchpad. Never in the current folder unless it is one of those, never in home, Downloads or /tmp outside the scratchpad, and never beside an input that lives elsewhere: bring outside inputs in first (new-work skill, step 5). If the write guard asks or refuses, put the file where its message says. When the work ends, follow the finish-work skill; never set `status: done` without it.
- Push early and often; never leave work only on this machine.
- Run heavy builds through buildq if this machine has it (RULES.md, "Resources").
- Don't touch other people's or sessions' folders, branches or running jobs.
- Never run bunya-connect or kill ssh processes: that drops everyone's cluster connection.
- Don't delete anything you didn't create. Before deleting anything you did create, check nothing running uses it.
- Data permissions: follow the project README's `permissions:` line (<the preset and answers that matter here>; RULES.md, "Data permissions"); an `ask` answer counts as no.
- Stop the servers, browsers and background jobs you start.
- On a new code branch, start with the goal commit (`~/code/how-i-ai/branches/branch-start`, or `git commit --allow-empty -m "Goal: ..."`); when you stop, add one empty `Status: <done | next: ... | blocked: ...>` commit. On an existing branch, read those first (`git log --format=%B <default>..<branch>`).
- Moving and deleting follow RULES.md ("Moving and deleting"): fix every reference in the same step, and every `rm` names literal paths.
- When you finish, get blocked or change the plan, append one dated line to <the parent task's `log.md` in its work folder, if there is one>: `YYYY-MM-DD HH:MM <who>: <what>, <where the detail is>`. Never edit earlier lines.
- Waiting on another task's step: don't do it yourself. Add `waiting on: <its work folder> for <the thing>` to your README, set `status: waiting`, watch that README, and carry on when the thing is done there (docs/10-orchestration.md, "Waiting on other tasks"; check the chain of waits doesn't come back to you).
- Questions for the person: ask only the ones your own task needs, in your own chat (in orchestrator mode, through your README); never repeat or list another task's. Ask as docs/10-orchestration.md ("How a decision is asked") says: the problem and context in plain terms, the recommendation and why, the alternative and its consequence, as buttons where possible.
- New problems: a few-minute fix that doesn't pull you off the goal, do inline. Anything bigger, suggest to the person in one line (what it is, where it goes in the tree, whether it blocks you) and start it only on their yes, as a task of its own (docs/10-orchestration.md). At level 6, start none: tell the person. In orchestrator mode, ask nobody: write the suggestion or question in your README, set `status: waiting` and stop.

Report: <what to send back: e.g. a short summary, the PR link, the paths of results, what is left open>. For a task in a tree: write the result in your README, then send the parent one send_message saying it's done and where to look. In orchestrator mode, send nothing: set your README's `status:` to done, waiting or blocked.
```

Add any project rules the agent must follow (the project README's decisions, the repo's `CONTRIBUTING.md` or `CLAUDE.md`) by pointing to the file, not by copying it. A task's brief is saved in the work folder it is for (`brief.md`), so a later session can read what was asked.
