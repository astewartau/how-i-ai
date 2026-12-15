---
name: finish-work
description: End a piece of work cleanly: update its README, promote and back up consequential results, push code, and delete what is no longer needed (temporary files, caches, build outputs, worktrees, the bulk of throwaway work). Use when a piece of work is done or abandoned, or when asked to wrap up or clean up after a task.
---

# Finish a piece of work

Work in the piece's folder, `~/projects/<project>/work/YYYY-MM-DD-slug/` (on Bunya, `$SCR/projects/...`).

1. **Code.** Commit and push every change made for this work. Note the repo@commit in the README's `code:`. If a branch or PR is still open, add an empty `Status: <done | next | blocked: ...>` commit to it (`git commit --allow-empty`) and say so in the README text.
2. **Consequential results** (`kind: consequential`: publishable, or behind a figure):
   - copy them to a new `<project>/data/YYYY-MM-DD-slug/` with a README from `~/code/how-i-ai/templates/data-README.md` (`source:` is this work folder + repo@commit), then `chmod -R a-w` it;
   - back it up (RDM: a dated folder with `README.md` and `CONTENTS.txt` beside the archives, chunked per subject or one archive under ~10 GB, and `SHA256SUMS`; or a OneDrive folder, or a GitHub repo, if the project's `permissions:` allow it: a Git host is an online service, so pushing there is publishing; RULES.md, "Data permissions") and verify the copy;
   - results or figures copied to a documents folder (OneDrive or similar) for people to open get a `README.md` beside them from `~/code/how-i-ai/templates/results-README.md` (question, answer, how it was made, key numbers, limits, files, where the work and `run.sh` are), so the folder makes sense on its own;
   - write where in `backup:` in both READMEs.
   - If the backup can't be made yet (RDM down, say), leave the copy where it is and write `backup: pending: <destination>, waiting on <what>` in both READMEs. The check lists it as minor (`backup-pending`) until it's done; whoever makes the copy later updates `backup:`.
3. **Rerun script.** If the work produced results anyone may need again (always for consequential work), check there is a `run.sh` that reproduces them from the inputs in one command: running the scripts, submitting the cluster jobs, and executing any notebook from start to end (`jupyter nbconvert --execute`). It writes job IDs and the code commit to `logs/`. Write it if it's missing, and name it in the README's `run:`.
4. **README.** Set `status: done` (or `abandoned`), `updated:` today (check `date`), and add a few lines of text: what was found, where the figures and numbers are, what is left. Add a dated line to the README's `## Sessions` list: finished, with the account and chat (`claude-whoami`, plus the chat's title if you can see it).
5. **Delete what is no longer needed**, made for this work only:
   - this folder's `tmp/` (always: delete it whole), other temporary files, caches, logs nobody will read, build outputs (`cargo clean`), worktrees whose branch is merged or pushed;
   - for throwaway work, the bulk data: keep the README, numbers, figures and the scripts that made them;
   - old copies: drafts, earlier versions of figures or tables that later ones replaced, earlier copies of data or code from a point in time, and duplicates of files kept elsewhere. Keep the final version, the code (in git), the inputs, and the results of experiments (those are outcomes, not old copies).
   Before deleting anything a job or service could use, check running processes and jobs (on a cluster, every running and pending job, including paths reached through variables in sourced scripts). Anything you didn't create, or that is shared: list it and ask; one OK covers the list.
6. **Strays.** List what this work wrote outside its folder: `/tmp`, the folder the session started in, home, Downloads, OneDrive. Move what is worth keeping into the work folder, delete the temporary rest, and say what you did. Anything you aren't sure you created: list it and ask.
7. **Stop** the dev servers, browsers and background jobs you started.
8. **Check:** `~/code/how-i-ai/layout/check-layout.sh --serious` and fix anything it reports for this folder.
9. **Report** in a few lines: what was kept and where it is backed up, what was deleted (and roughly how much space it freed), what is still open.
