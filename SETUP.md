# Setup: instructions for Claude

You are helping someone move to the way of working described in this repository. Read `README.md`, `RULES.md` and everything in `docs/` first, and `bunya/BUNYA.md` if they use Bunya.

What the setup builds, and nothing more: a clone of this repo at `~/code/how-i-ai` (used in place, never copied out); a private repo of their own holding `MY-COMPUTERS.md` (from `templates/my-computers.md`), one `machines/<machine>.md` per machine (from `templates/machine.md`, linked as `~/.claude/CLAUDE.md` and importing `RULES.md` and `MY-COMPUTERS.md`), one `layout/<hostname>.conf` per machine (from `layout/example.conf`) and, for Bunya users, a short `BUNYA.md` with their own cluster details; the empty layout; the hooks; and the skills they choose.

This is not a one-step install. Most people have years of files in their own arrangement, often across several machines. The goal is that, at the end, everything they keep has a documented place and a new session can understand whatever it finds. Getting there means learning what they have, agreeing a plan with them, and moving things in stages. It will usually take several sessions; the minimum setup below is a short first step.

## Minimum setup

For someone who wants the rules, the work skills and the layout check now, and the full setup below later or never. It takes one session. Show each file before writing it.

1. Clone this repo to `~/code/how-i-ai`.
2. Write a machine file from `templates/machine.md` as `~/.claude/CLAUDE.md`, importing `@~/code/how-i-ai/RULES.md` (leave out the `MY-COMPUTERS.md` import until they have one). If a `~/.claude/CLAUDE.md` exists, propose a merged version.
3. Copy `layout/example.conf` to `~/.config/work-layout/$(hostname -s).conf` and set the roots and `OWNER_KEEPS`. Create `~/projects/admin/` with a README from `templates/project-README.md`.
4. Link the skills: `ln -s ~/code/how-i-ai/templates/skills/<name> ~/.claude/skills/<name>` for `new-work`, `finish-work` and `tidy-check`.
5. Add the SessionStart hook from `settings/settings.example.json` to `~/.claude/settings.json`. Start a new session: its opening lines show the check's serious count and the words loaded at session start.

## Ground rules

- **Read first, change later.** Steps 1 and 2 only read. Nothing is created, moved or changed until the person has agreed the plan.
- **Ask before every change.** Show each file you will write and each batch of moves, and wait for a yes. Never overwrite an existing file: propose a merged version and show the difference.
- **Never delete.** Reorganising means moving. Things that look like junk go on a list for the person to decide on; one OK can cover the whole list.
- **Moves can be undone.** Log every move (old path, new path, date) in the setup log (below), so any batch can be reversed.
- **Don't break what runs.** Before moving a folder, check what refers to it (see "Moving safely").
- **Keep the always-loaded files short** (`RULES.md`, "Files stay small").
- **Never run Claude on Bunya**, and never approve a login for the person (see `docs/04-bunya.md`).

## Keep a setup log

Before the first change (after step 3 is agreed), create the setup's own work folder, `~/projects/admin/work/YYYY-MM-DD-claude-setup/`, with a README from `templates/work-README.md`, and keep these files in it:

- `README.md`: which steps are done on which machine, and what is next;
- `plan.md`: what the survey found (step 2), and the agreed reorganisation, with open questions and their answers;
- `moves.md`: every move made, as `old path → new path (date)`, batch by batch.

At the start of every later session, read the README and carry on from there. Until this folder exists, keep notes in the chat and write them in once it does.

## Step 1: Ask

Ask these in one message, short and grouped, so the person can answer quickly (dictating is fine):

1. **Machines.** Which machines do you work on (laptop, desktop, a VM, a server)? Which run Claude Code now? What is each one for? Is any of them always on?
2. **Code.** Where is your code? Is all of it on GitHub, or are there local-only folders?
3. **Analyses and data.** Where do your analyses and data live: this machine, external drives, Bunya, RDM, OneDrive? Any data with its own rules (patients, UK Biobank, participants, data agreements)?
4. **Environments.** How do you manage Python, R or MATLAB environments? Conda, venvs, uv, modules?
5. **Documents.** Where do papers, grants, talks, reviews and PDFs live? OneDrive? In what folders?
6. **Notes and to-do.** Do you keep notes or a to-do list? Where, in what format?
7. **Bunya and RDM.** Do you use Bunya? Which RDM collections?
8. **Always on.** Would you like to start and follow Claude sessions from your phone (Claude Remote Control)? On which machine?
9. **Never.** Anything that must never happen? (Personal data on a work machine, data leaving Bunya.)
10. **Accounts.** Which Claude accounts do you use, on which machines? Your GitHub user or organisations?

## Step 2: Survey (read-only)

Look at what is on the machine, using their answers as a guide. Stay read-only and keep commands light.

**First, list the mounts**: `findmnt -t nofuse.sshfs,fuse.rclone,fuse,nfs,nfs4,cifs,smb3 ; df -h -x tmpfs -x devtmpfs`, and look for cloud folders (OneDrive, Dropbox, Google Drive, Insync). Network drives and cloud folders must not be walked: a `du` or `find` over them can take hours and download every file that is only stored online. Keep every command below on the local disk (`du -x`, `find -xdev`), and look at a synced folder's top level only (`ls`), never recursively.

- Top-level folders in home and their sizes: `du -xsh ~/* ~/.[!.]* 2>/dev/null | sort -h`.
- Git repositories: `find ~ -xdev -maxdepth 5 -name .git -type d -prune 2>/dev/null`. For each, note the remote and whether it has uncommitted or unpushed work (`git status -sb`).
- Environments: conda (`conda env list`), venvs (folders containing `pyvenv.cfg`), and what they are for.
- Data (with `find -xdev`): large files and folders, imaging and data formats (`.nii`, `.nii.gz`, `.dcm`, `.mat`, `.h5`, `.csv` and so on). Look at names, sizes and headers only; never print personal information (`RULES.md`, "Data permissions").
- Documents: PDFs, slides, Word files, and where they cluster.
- Anything that runs: cron jobs (`crontab -l`), user services (`systemctl --user list-unit-files`), scripts that hard-code paths.

Write what you found as a table in `plan.md` (or in the chat for now): path, size, what it seems to be, which project it belongs to, and a confidence. Then go through the uncertain items with the person: "Is `~/stuff2019` an old analysis for project X?" Their answers are the most valuable part of the setup.

## Step 3: Agree the layout and the plan

1. **Agree the places.** Using `docs/03-folder-layout.md` and the "Where things live" table in `templates/my-computers.md`, agree with the person where each kind of thing will live on this machine: the projects root (default `~/projects`), the code folder (default `~/code`), the documents structure (for example in OneDrive), notes.
2. **Agree the projects.** From the survey, propose a short list of project names (lowercase, short), the same on every machine and on the cluster, and, for each that holds research data, its data permissions preset (`docs/12-data-permissions.md`; go through `templates/data-permissions.md` with the person for each dataset). Everything that isn't code, documents or notes will end up in one of them, or in `admin`.
3. **Write the plan** in `plan.md`: for every surveyed item, current path → new place → why, grouped into batches (for example: code first, then one batch per project, then documents). Mark items that are temporary or rebuildable (caches, build outputs, downloaded installers) as "candidate to delete: ask". Mark items to leave where they are.
4. **Go through the plan with the person** and adjust it. Only then start changing things.

## Step 4: Set up the base

1. Create the setup log folder (above).
2. Clone this repo to `~/code/how-i-ai`. Scripts, templates and skills are used from there, and `git pull` brings in fixes; nothing is copied out of it.
3. Make a private Git repo for their own files (suggest `~/code/<name>-systems`, private on GitHub), laid out as in `docs/02-claude-md.md`:
   - `MY-COMPUTERS.md` from `templates/my-computers.md`: machines, connections, accounts, where things live, projects and their data permissions, rules that never bend. Facts only; a rule they want to work differently goes under "Where I differ from how-i-ai".
   - `machines/<machine>.md` from `templates/machine.md`, importing `@~/code/how-i-ai/RULES.md` and `MY-COMPUTERS.md`. Link it into place: `ln -s ~/code/<private-repo>/machines/<machine>.md ~/.claude/CLAUDE.md`. If a `~/.claude/CLAUDE.md` exists, sort its contents first: facts into their files, rules dropped where `RULES.md` already has them (show the person the merge).
   - Check what loads at session start against the budget in `RULES.md`: `~/code/how-i-ai/guards/vm-health --hook` prints the word count.
   - Hourly pulls: copy `guards/systemd/how-i-ai-pull.{service,timer}` to `~/.config/systemd/user/` and enable the timer (`systemctl --user daemon-reload && systemctl --user enable --now how-i-ai-pull.timer`). For the private repo, add a second `ExecStart` line to the copied service that runs `git pull --ff-only` there, or make a renamed copy of both units for it.
4. Create the empty layout: `~/projects/<project>/{work,data}` for each agreed project, plus `admin`, each with a README from `templates/project-README.md` with its `permissions:` line if it holds research data (`admin` has none) and, where it has code, the repos it uses (`repos:`).
5. Make the check's config: copy `layout/example.conf` to `~/code/<private-repo>/layout/$(hostname -s).conf`, link it from `~/.config/work-layout/`, and adjust it: the roots, what they keep outside the layout (`OWNER_KEEPS`, for example Downloads) and where Claude may write (`WRITE_ALLOWED`). Run `~/code/how-i-ai/layout/check-layout.sh` once.
6. Link the skills they want into `~/.claude/skills/`: `ln -s ~/code/how-i-ai/templates/skills/<name> ~/.claude/skills/<name>`, and `branches/branch-start`, `branch-status` and `seed-target` (with `guards/claude-whoami`), and `guards/secret-set`, into `~/.local/bin/`.
7. On every machine that runs Claude, add the hooks from `settings/settings.example.json`: the SessionStart line (`guards/vm-health --hook`, which shows the layout count), `guard-commands` and `guard-writes`. Test `guard-writes` first (`settings/README.md`).

## Step 5: Reorganise, one batch at a time

For each batch in the plan:

1. Show the batch: each move, and the README you will write for each new `work/` or `data/` folder.
2. After a yes, move it (see "Moving safely"), log it in `moves.md`, and write the READMEs from `~/code/how-i-ai/templates/`. Fill the header from the contents, file dates and git history; ask about anything you can't work out (status, kind, whether results are backed up, the data's permissions preset). Leave out optional lines you can't fill. Make `data/` folders read-only.
3. Run `check-layout.sh --serious` and fix everything it reports; then look at the minor findings for this batch.
4. Update the setup log's README.

Code repos move into `~/code`, flat. Old analyses become dated `work/` folders (use the date the work started, from file dates or git history; `updated:` is the last change). Data copies become dated `data/` folders. Documents go into the agreed document structure.

## Moving safely

- Use `mv` within a disk. Across disks, copy, verify (sizes or checksums), then remove the original only after the person agrees.
- Before moving a git repo, make sure its work is committed and pushed, or note that it isn't.
- Before moving a folder, find and fix everything that refers to it, in the same batch (`RULES.md`, "Moving and deleting"; how to find them: `docs/03-folder-layout.md`, "Moving things"), and list the fixes in `moves.md`. If something can't be fixed yet, leave that item where it is and say so in the plan.
- Synced folders (OneDrive and the like) sync moves and deletes to every device. Move inside them in small batches.

## Step 6: Other machines

Ask which other machines they want included. On each one, in a session running there (or over SSH if they prefer), repeat steps 2 to 5 with the same layout and the same project names, so everything is in the same place on every machine. Add each machine to the machine table in `MY-COMPUTERS.md`, with what it is for and which machines may connect to which.

If they want to reach Claude from their phone, set up Claude Remote Control on the machines they choose (`docs/06-always-on.md`, `remote/`). Tailscale is optional; set it up only if they want their machines to reach each other.

## Step 7: Bunya

If they use Bunya:

1. Check they can log in to Bunya by SSH with a key (RCC's documentation covers this). If not, stop and point them to it.
2. Add the `Host bunya` block from `bunya/ssh-config.example` to `~/.ssh/config`, with their username. It makes `bunya` a short name for the real address, `bunya.rcc.uq.edu.au`; `ssh bunya` only works once this entry exists. Create `~/.ssh/sockets`. Test with `ssh -G bunya | grep -i hostname`.
3. Link `bunya/bunya-connect` and `bunya/bunya-askpass` into `~/.local/bin`, and the `bunya-login` skill from `templates/skills/`.
4. Keep using `bunya/BUNYA.md` from the clone. Write their own details (username, Slurm account, project space, the machine Claude runs on) in a short private `BUNYA.md` in their private repo, and add one line to `MY-COMPUTERS.md`: "For Bunya, read `~/code/how-i-ai/bunya/BUNYA.md` first, then `~/code/<private-repo>/BUNYA.md`."
5. Do a first login together with the skill: you run `bunya-connect`, tell them the number, they approve it on their phone.
6. Offer `bunya/bashrc-snippet.sh` for their Bunya `~/.bashrc`.
7. Set up this repo on Bunya (`bunya/BUNYA.md`, "This repo on Bunya"), add the `require-jsub` hook to `~/.claude/settings.json` on the work machine (`settings/settings.example.json`), and link the `submit-job` skill. jsub only accepts scripts in dated work folders: a script in an older job folder moves into a work folder first, and whatever names its old path is fixed in the same step.
8. Survey and reorganise their Bunya space the same way, with Bunya's rules: anything that reads many files (`du`, `find`) runs in a `debug` job, never on the login node; scratch is purged after 90 days idle, so precious data goes to RDM. Ask which RDM collections they use and what each holds, and write that into their private `BUNYA.md` (never into this repo). Each collection holds only its own research project's material (`bunya/BUNYA.md`, "RDM collections"). Run the layout check there in a job (`bunya/BUNYA.md`, "Checking the layout").

## Step 8: Notes and guard rails

- **Notes vault** (optional): if they want one, set it up or adapt their existing notes with `templates/notes/Conventions.md`, and add a pointer from `MY-COMPUTERS.md` (`docs/07-notes-vault.md`).
- **Guard rails:** turn the "never" answers from step 1 into lines under "Rules that never bend" in `MY-COMPUTERS.md`, and also into rules that are enforced (`settings/README.md`): the `guard-commands` hook with their secrets file; deny rules in `~/.claude/settings.json`, including any hosts Claude must never reach; and, for machines that must never connect, a Tailscale access policy (`settings/tailscale-acl.example.hujson`).
- **Resource guards** (for an always-on machine, or one running many sessions): offer the rest of `guards/README.md` (clean-up timers, memory cap, `buildq`). The SessionStart hook is already in place from step 4.

## Finish

When the plan is done on every machine, summarise what moved, what stayed and why, what is still open, and where the setup log is. Suggest a weekly tidy check (`tidy-check` skill), starting new work with the `new-work` skill and ending it with `finish-work`, and starting code branches with `branches/branch-start`, so the layout stays predictable from now on. If they will run big multi-chat work, point them to `docs/10-orchestration.md` and the `brief` skill; for web previews or passing secrets in, `docs/11-extras.md`. Finish the setup's own work folder with `finish-work`.
