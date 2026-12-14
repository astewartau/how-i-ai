# Setup: instructions for Claude

You are helping someone move to the way of working described in this repository. Read `README.md` and everything in `docs/` first, and `bunya/BUNYA.md` if they use Bunya.

This is not a one-step install. Most people have years of files in their own arrangement, often across several machines. The goal is that, at the end, everything they keep has a documented place and a new session can understand whatever it finds. Getting there means learning what they have, agreeing a plan with them, and moving things in stages. It will usually take several sessions.

## Ground rules

- **Read first, change later.** Steps 1 and 2 only read. Nothing is created, moved or changed until the person has agreed the plan.
- **Ask before every change.** Show each file you will write and each batch of moves, and wait for a yes. Never overwrite an existing file: propose a merged version and show the difference.
- **Never delete.** Reorganising means moving. Things that look like junk go on a list for the person to decide on, item by item.
- **Moves can be undone.** Log every move (old path, new path, date) in the setup log (below), so any batch can be reversed.
- **Don't break what runs.** Before moving a folder, check what refers to it (see "Moving safely").
- **Keep the always-loaded file short.** The machine `CLAUDE.md` stays under about 150 lines; detail goes into guides read when needed.
- **Never run Claude on Bunya**, and never approve a login for the person (see `docs/04-bunya.md`).

## Keep a setup log

Before the first change (after step 3 is agreed), create the setup's own work folder, `~/work/projects/admin/work/YYYY-MM-DD-claude-setup/`, with a README from `templates/work-README.md`, and keep these files in it:

- `inventory.md`: what the survey found (step 2);
- `plan.md`: the agreed reorganisation, with open questions and their answers;
- `moves.md`: every move made, as `old path → new path (date)`, batch by batch;
- `progress.md`: which steps are done on which machine, and what is next.

At the start of every later session, read `progress.md` and carry on from there. Until this folder exists, keep notes in the chat and write them in once it does.

## Step 1: Ask

Ask these in one message, short and grouped, so the person can answer quickly (dictating is fine):

1. **Machines.** Which machines do you work on (laptop, desktop, a VM, a server)? Which run Claude Code now? What is each one for? Is any of them always on?
2. **Code.** Where is your code? Is all of it on GitHub, or are there local-only folders?
3. **Analyses and data.** Where do your analyses and data live: this machine, external drives, Bunya, RDM, OneDrive? Any data with privacy rules (patients, UK Biobank, participants)?
4. **Environments.** How do you manage Python, R or MATLAB environments? Conda, venvs, uv, modules?
5. **Documents.** Where do papers, grants, talks, reviews and PDFs live? OneDrive? In what folders?
6. **Notes and to-do.** Do you keep notes or a to-do list? Where, in what format?
7. **Bunya and RDM.** Do you use Bunya? Which RDM collections?
8. **Always on.** Would you like to start and follow Claude sessions from your phone (Claude Remote Control)? On which machine?
9. **Never.** Anything that must never happen? (Personal data on a work machine, deleting from a synced folder, data leaving Bunya.)

## Step 2: Survey (read-only)

Look at what is on the machine, using their answers as a guide. Stay read-only and keep commands light:

- Top-level folders in home and their sizes: `du -sh ~/* ~/.[!.]* 2>/dev/null | sort -h` (skip synced folders' contents if they are large; their top level is enough at first).
- Git repositories: `find ~ -maxdepth 5 -name .git -type d -prune 2>/dev/null`. For each, note the remote and whether it has uncommitted or unpushed work (`git status -sb`).
- Environments: conda (`conda env list`), venvs (folders containing `pyvenv.cfg`), and what they are for.
- Data: large files and folders, imaging and data formats (`.nii`, `.nii.gz`, `.dcm`, `.mat`, `.h5`, `.csv` and so on). Look at names, sizes and headers only; never print record-level data about people.
- Documents: PDFs, slides, Word files, and where they cluster.
- Anything that runs: cron jobs (`crontab -l`), user services (`systemctl --user list-unit-files`), scripts that hard-code paths.

Write what you found as a table in `inventory.md` (or in the chat for now): path, size, what it seems to be, which project it belongs to, and a confidence. Then go through the uncertain items with the person: "Is `~/stuff2019` an old analysis for project X?" Their answers are the most valuable part of the setup.

## Step 3: Agree the layout and the plan

1. **Agree the places.** Using `docs/03-folder-layout.md` and the table in `templates/CLAUDE.md`, agree with the person where each kind of thing will live on this machine: the work root (default `~/work`), the code folder (default `~/code`), the documents structure (for example in OneDrive), notes.
2. **Agree the projects.** From the survey, propose a short list of project names (lowercase, short). Everything that isn't code, documents or notes will end up in one of them, or in `admin`.
3. **Write the plan** in `plan.md`: for every surveyed item, current path → new place → why, grouped into batches (for example: code first, then one batch per project, then documents). Mark items that are temporary or rebuildable (caches, build outputs, downloaded installers) as "candidate to delete: ask". Mark items to leave where they are.
4. **Go through the plan with the person** and adjust it. Only then start changing things.

## Step 4: Set up the base

1. Create the setup log folder (above).
2. Write the machine `CLAUDE.md` from `templates/CLAUDE.md`, filled in from the answers and the agreed plan. It goes in `~/.claude/CLAUDE.md`. If they have several machines, the shared part (machine table, where things live, rules) can go in one file in a private Git repo checked out on every machine and imported with `@path/to/file.md` (see `docs/02-claude-md.md`).
3. Create the empty layout: `~/work/projects/<project>/{work,data}` for each agreed project, plus `admin`. Copy the README templates to `~/work/templates/`.
4. Copy `layout/check-layout.sh` and a config made from `layout/example.conf` (named after `hostname -s`). Run it once.
5. Copy the skills in `templates/skills/` that they want to `~/.claude/skills/`.

## Step 5: Reorganise, one batch at a time

For each batch in the plan:

1. Show the batch: each move, and the README you will write for each new `work/` or `data/` folder.
2. After a yes, move it (see "Moving safely"), log it in `moves.md`, and write the READMEs. Fill README fields from the contents, file dates and git history; ask about anything you can't work out (status, whether results are backed up, privacy class). Make `data/` folders read-only.
3. Run `check-layout.sh` and fix what it reports.
4. Update `progress.md`.

Code repos move into `~/code`, flat. Old analyses become dated `work/` folders (use the date the work started, from file dates or git history). Data copies become dated `data/` folders. Documents go into the agreed document structure.

## Moving safely

- Use `mv` within a disk. Across disks, copy, verify (sizes or checksums), then remove the original only after the person agrees.
- Before moving a git repo, make sure its work is committed and pushed, or note that it isn't.
- Before moving a folder, check what refers to it: running processes (`/proc/*/cwd`), cron and services, scripts and configs that name the path (`grep -r` in their code), symlinks into it, and environments (venvs and conda envs store absolute paths and break when moved; rebuild them, or leave a symlink).
- If anything might still use the old path, leave a symlink there and note it in `moves.md`. Remove symlinks later, once nothing uses them.
- Synced folders (OneDrive and the like) sync moves and deletes to every device. Move inside them in small batches, and never delete in bulk.

## Step 6: Other machines

Ask which other machines they want included. On each one, in a session running there (or over SSH if they prefer), repeat steps 2 to 5 with the same layout and the same project names, so everything is in the same place on every machine. Add each machine to the machine table in `CLAUDE.md`, with what it is for and which machines may connect to which.

If they want to reach Claude from their phone, set up Claude Remote Control on the machines they choose (`docs/06-always-on.md`, `remote/`). Tailscale is optional; set it up only if they want their machines to reach each other.

## Step 7: Bunya

If they use Bunya:

1. Check they can log in to Bunya by SSH with a key (RCC's documentation covers this). If not, stop and point them to it.
2. Add the `Host bunya` block from `bunya/ssh-config.example` to `~/.ssh/config`, with their username. It makes `bunya` a short name for the real address, `bunya.rcc.uq.edu.au`; `ssh bunya` only works once this entry exists. Create `~/.ssh/sockets`. Test with `ssh -G bunya | grep -i hostname`.
3. Install `bunya/bunya-connect` and `bunya/bunya-askpass` to `~/.local/bin`, and the `bunya-login` skill from `templates/skills/`.
4. Copy `bunya/BUNYA.md` to where they keep private guides, fill in the placeholders (username, Slurm account, project space, `<work machine>`), and add a one-line pointer to it in `CLAUDE.md`.
5. Do a first login together with the skill: you run `bunya-connect`, tell them the number, they approve it on their phone.
6. Offer `bunya/bashrc-snippet.sh` for their Bunya `~/.bashrc`.
7. Survey and reorganise their Bunya space the same way, with Bunya's rules: anything that reads many files (`du`, `find`) runs in a `debug` job, never on the login node; scratch is purged after 90 days idle, so precious data goes to RDM. Ask which RDM collections they use and what each holds, and write that into their private Bunya guide (never into this repo).

## Step 8: Notes and guard rails

- **Notes vault** (optional): if they want one, set it up or adapt their existing notes with `templates/notes/Conventions.md`, and add a pointer from `CLAUDE.md` (`docs/07-notes-vault.md`).
- **Guard rails:** turn the "never" answers from step 1 into deny rules in `~/.claude/settings.json` (`settings/settings.example.json`), as well as lines in `CLAUDE.md`.

## Finish

When the plan is done on every machine, summarise what moved, what stayed and why, what is still open, and where the setup log is. Suggest a weekly tidy check (`tidy-check` skill), and starting new work with the `new-work` skill so the layout stays predictable from now on.
