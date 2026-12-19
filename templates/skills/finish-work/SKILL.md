---
name: finish-work
description: Use when work is done or abandoned, or on a request to wrap up or clean up: update its README, back up results, push code, delete temporary files.
---

# Finish a piece of work

Work in the piece's folder, `~/projects/<project>/work/YYYY-MM-DD-slug/` (on Bunya, `$SCR/projects/...`).

1. **Before finishing.** If the README has a `## Before finishing` section, do each step, or, where one can't or shouldn't be done, write why in the findings text (a decision that is the person's goes to them as a question). Then delete the section.
2. **Code.** Commit and push every change made for this work. Note the repo@commit in the README's `code:`. If a branch or PR is still open, add an empty `Status: <done | next: ... | blocked: ...>` commit to it (`git commit --allow-empty`) and say so in the README text.
3. **Consequential results** (`kind: consequential`: publishable, or behind a figure):
   - copy them to a new `<project>/data/YYYY-MM-DD-slug/` with a README from `~/code/how-i-ai/templates/data-README.md` (`source:` is this work folder + repo@commit), then `chmod -R a-w` it;
   - back it up (RDM, packed as the Bunya guide's "Storage" section says; or a OneDrive folder; a private Git repo only if the data's Q5 allows it; a public one is publishing: `docs/12-data-permissions.md`) and verify the copy;
   - results or figures copied to a documents folder (OneDrive or similar) for people to open get a `README.md` beside them from `~/code/how-i-ai/templates/results-README.md` (`docs/03-folder-layout.md`, "Results for people to open");
   - write where in `backup:` in both READMEs.
   - If the backup can't be made yet (RDM down, say), leave the copy where it is and write `backup: pending: <destination>, waiting on <what>` in both READMEs. The check lists it as minor (`backup-pending`) until it's done; whoever makes the copy later updates `backup:`.
4. **Rerun script.** If the work produced results anyone may need again (always for consequential work), check there is a `run.sh` that reproduces them from the inputs in one command: running the scripts, submitting the cluster jobs, and executing any notebook from start to end (`jupyter nbconvert --execute`). It writes job IDs and the code commit to `logs/`. Write it if it's missing, and name it in the README's `run:`.
5. **README and findings.** Set `status: done` (or `abandoned`), `updated:` today (check `date`), and write the `## Findings` section: what was found, negative results included, and where the figures and numbers are; then what is left. Refresh `claude:` as the template says.
   For each finding ask: would knowing this change what someone does the next time they work on this project (repeat a failed approach, choose a method, trust a result)? If so, add one line to the `## Findings` section of the project's note in the notes vault (the project README's `note:`; make the note, following the vault's `Conventions.md`, if there is none): a present fact naming this work folder's path, with nothing the data's `permissions:` keeps off the documents folder. Edit or remove any line there it changes. With no notes vault, the line goes in a `## Findings` section of the project README. Decisions that govern a repo or rule go in that file instead (RULES.md, "Files stay small").
6. **Delete what is no longer needed**, made for this work only:
   - this folder's `tmp/` (always: delete it whole), other temporary files, caches, logs nobody will read, build outputs (`cargo clean`), worktrees whose branch is merged or pushed;
   - for throwaway work, the bulk data: keep the README, numbers, figures and the scripts that made them;
   - old copies: drafts, earlier versions of figures or tables that later ones replaced, earlier copies of data or code from a point in time, and duplicates of files kept elsewhere. Keep the final version, the code (in git), the inputs, and the results of experiments (those are outcomes, not old copies).
   Before deleting, check what is running, and ask about anything you didn't create (RULES.md, "Moving and deleting").
7. **Strays.** List what this work wrote outside its folder: `/tmp`, the folder the session started in, home, Downloads, OneDrive. Move what is worth keeping into the work folder, delete the temporary rest, and say what you did. Anything you aren't sure you created: list it and ask.
8. **Stop** the dev servers, browsers and background jobs you started.
9. **Check:** `~/code/how-i-ai/layout/check-layout.sh --serious` and fix anything it reports for this folder. On Bunya the check runs only in a job: use the next layout-check job's output (`~/code/how-i-ai/bunya/BUNYA.md`, "Checking the layout").
10. **Report** in a few lines: what was kept and where it is backed up, what was deleted (and roughly how much space it freed), what is still open.
