---
name: brief
description: Write the brief for an agent or a worker session, so the standing rules travel with every task. Use whenever you hand work to an agent (Agent tool) or start a worker session.
---

# Brief for an agent or worker

Fill in this template and send it as the brief. Leave out a line only if it can't apply. The agent knows only what the brief says.

```
Goal: <what to do and why, in two or three lines>
Owner: <who owns this work: the session or person the agent reports to; others leave its folders alone>
Work folder: <~/projects/<p>/work/YYYY-MM-DD-slug/ (create it with the new-work skill if it doesn't exist)>
Repos: <repo, branch or worktree to use; for a new branch, its name>
Inputs: <data folders, files, issues, PRs to read first>
Done or ruled out: <what has been tried, what is already known, so it isn't repeated>
Scope: <what is in; what is out; files or folders not to touch>
Stop and report if: <the conditions to come back instead of carrying on, e.g. a decision that is the person's, a failing test you can't explain>

Standing rules:
- You work under the chat that started you: don't change a README's `claude:` line. (A worker *session* given this brief sets `claude:` when it starts, with `claude-whoami` and its chat title, and adds a `## Sessions` line.)
- Write only in the work folder above (temporary files in its `tmp/`), the repo you are changing, or your session scratchpad. Never in the current folder unless it is one of those, never in home, Downloads or /tmp outside the scratchpad, and never beside an input that lives elsewhere: bring outside inputs in first (new-work skill, step 5). If the write guard asks or refuses, put the file where its message says. When the work ends, follow the finish-work skill; never set `status: done` without it.
- Push early and often; never leave work only on this machine.
- Run heavy builds through buildq if this machine has it (~/code/how-i-ai/guards/buildq).
- Don't touch other people's or sessions' folders, branches or running jobs.
- Never run bunya-connect or kill ssh processes: that drops everyone's cluster connection.
- Don't delete anything you didn't create. Before deleting anything you did create, check nothing running uses it.
- Data permissions (RULES.md, "Data permissions", and the project README's `permissions:` line: <the preset and answers that matter here>): no personal information in the chat unless Q1 allows it (strip or map it first); view images (open or render them to look at) only if Q2 allows, while analysing them by script is fine; private online spaces only if Q5 allows, and uploading to any other online service is publishing; no volumes in git; an `ask` answer counts as no.
- Stop the servers, browsers and background jobs you start.
- On a new code branch, start with the goal commit (`branch-start`, or `git commit --allow-empty -m "Goal: ..."`); when you stop, add one `Status: ...` empty commit. On an existing branch, read those first (`git log --format=%B <default>..<branch>`).
- Move nothing without fixing every reference in the same step; never leave a link at the old path. Every `rm` names literal paths.
- When you finish, get blocked or change the plan, append one dated line to <the big job's `log.md` in its work folder, if there is one>: `YYYY-MM-DD HH:MM <who>: <what>, <where the detail is>`. Never edit earlier lines.

Report: <what to send back: e.g. a short summary, the PR link, the paths of results, what is left open>
```

Add any project rules the agent must follow (the project README's decisions, the repo's `CONTRIBUTING.md` or `CLAUDE.md`) by pointing to the file, not by copying it. A worker session's brief is saved in the work folder it is for (`brief.md`), so a later session can read what was asked.
