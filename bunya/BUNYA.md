# Bunya and RDM

*Layer: UQ and lab.* The general rules every session follows are in `RULES.md`; this guide adds what is specific to Bunya and RDM, and is read before any Bunya work.

The guide for UQ's Bunya cluster and RDM storage. "The person" is whoever uses it: the one who approves logins and makes the decisions. Copy it somewhere Claude can read (for example a private repo of your own guides), or keep a clone of this repo and point to it. Keep your own details (username, account, project space, RDM collections, project names) in a short private file (`BUNYA.md` in your private repo), and add one line to your `CLAUDE.md`: "For Bunya, read `<path>/BUNYA.md` first, then `<path to your private file>`."

Placeholders: `<username>` (your UQ username), `<account>` (your Slurm account, from your group lead or RCC), `<project-space>` (your group's `/scratch/project` folder, if any), `<work machine>` (where Claude runs).

Bunya is used for heavy compute and research data. It is reached over SSH from `<work machine>`.

## Connecting

Bunya's login address is `bunya.rcc.uq.edu.au`. `bunya` is only a short name for it, defined in `~/.ssh/config` (see `ssh-config.example`); every command here relies on that entry. Bunya uses an Okta Verify push with number matching, so the person approves each login on their phone. A connection lasts about 12 hours through an SSH master. RCC allows SSH multiplexing; keep the master on this user account only, close it when done (`ssh -O exit bunya`), and never relay or automate MFA approval.

1. Run `~/.local/bin/bunya-connect`. It prints something like `Push code 82 sent`.
2. **Tell the person the code, clearly and immediately.** They choose that number on their phone. Use a push notification if they may not be watching the chat.
3. When they say they have approved it, run `bunya-connect ok`. It prints `BUNYA_SOCKET_UP`.
4. Then run everything as `ssh -o BatchMode=yes bunya '...'`. Compute nodes (`bun*`) and `rsync`/`scp` reuse the same connection.

`bunya-connect check` shows whether the connection is up. Only the main session may run `bunya-connect`. Agents must not start it, run `bunya-connect ok`, or `pkill` ssh processes, because that kills everyone's connection. Put this in every brief for an agent that uses Bunya.

## Rules from RCC

Source: RCC's documentation, https://docs.hpc.rcc.uq.edu.au/ (formerly github.com/UQ-RCC/hpc-docs). Last checked 2026-11-16. Breaking these can get jobs killed or the account suspended. Re-check the documentation from time to time and update this section with the date checked.

- **No AI agents on Bunya itself.** RCC: "Commercial LLM services … such as Claude … are not permitted on Bunya." Drive Bunya only over SSH from `<work machine>`. Never start Claude on a Bunya login or compute node.
- **Data permissions** (how-i-ai `RULES.md`, "Data permissions", and `docs/12-data-permissions.md`) apply to Bunya data as anywhere. The project README's `permissions:` line names the dataset's preset and answers; `ask` means the strictest answers hold. Unless they allow it, personal information (names, dates of birth, exact scan dates, hospital or biobank IDs, faces, files mapping study codes to people) is stripped or mapped by a script before anything reaches the chat.
- **Login nodes: no computing at all, however small.** Only edit, list, submit and check jobs. Builds, installs (pip, conda, R, `git clone` + cargo), untar, copies to or from RDM and any script run go in a job. Short tasks: `--qos=debug` (about 4 CPUs, 32G, 1 h). Apptainer exists only on compute nodes.
- **Scheduler etiquette.** Check status at most once a minute (prefer `--dependency`). Don't resubmit a failed job without finding out why. If a submission is rejected (account, QoS, limit), stop and report: never try other partitions, QoS or accounts. No recursive scans (`find`, `du`, `ls -R`, `rg`) over the `/scratch`, `/home` or `/QRISdata` roots; run `du` on RDM inside a job.

## Jobs

- **Submit every job with `~/bin/jsub <script>`** (from this repo's `bunya/jsub`; copy it to `~/bin/` on Bunya). It refuses a job unless the script is in a dated work folder with a README, every resource below is stated, the log goes to that folder's `logs/`, TMPDIR is set to `/scratch/temp/$SLURM_JOB_ID`, and no `gpu_viz` or `viz` is used. Then it calls `sbatch`, appends the job to `logs/jobs.tsv` and keeps a copy of the script as `logs/<jobid>.sbatch`. `jsub --check <script>` only checks. On `<work machine>` a Claude Code hook (`bunya/require-jsub`) blocks `sbatch` sent over ssh, so every job goes through jsub. The `submit-job` skill has the steps. There are no exceptions: a script in an older folder moves into a work folder first, with whatever names its old path fixed.
- Every job states all its resources: `--account=<account> --partition --qos --cpus-per-task --mem --time`. Default walltime is 30 min; maximum 14 days on `general`, 7 days on GPU partitions. GPUs default to zero.
- QoS (checked 2026-11-16): `normal` (CPU only, 1536 CPUs per user), `debug` (1 h, 2 running / 20 submitted), `short` (12 h, 2 running / 20 submitted), `gpu` (1 week, 4 GPUs, at most 4 H100s, 4 running / 100 submitted). There is no `mig` or `sxm` QoS any more. Arrays: at most 1000 tasks; throttle with `%n`. A group CPU quota can make big arrays queue. Check current limits in RCC's documentation.
- Fair share charges what you request, not what you use. Size requests from a test run (`seff <id>`, `jobstats <id>`). Past 15M billing minutes, jobs stop with `AssocGrpBillingMinutes`; check usage with `sshare` (usage has a 28-day half-life).
- **GPU partitions:** `gpu_cuda` (H100 PCIe, L40S, A100; 40 GB MIG slices with `--gres=gpu:1 --constraint=cuda40gb --batch=cuda40gb`), `gpu_sxm` (H100 SXM) and `gpu_rocm`, all with `--qos=gpu` (or `debug`/`short`).
  - **Never submit to `gpu_viz` or use the `viz` QoS** (sbatch, srun or salloc): they are for onBunya desktops. RCC terminated a group member's jobs there (16 Nov 2026) when agents chose them because they started fastest. The L40 (not L40S) and A16 cards are only in `gpu_viz`, so they are off-limits.
  - **`gpu_sxm` only with a CUDA runtime of 12.2 or newer**, including inside containers and wheels (e.g. PyTorch cu124+). Older runtimes fault the H100 SXM and take the node out. On `Operation not permitted`, move to `gpu_cuda` or upgrade; never work around it.
  - Idle GPU jobs are deleted automatically (GPU idle for 4 h). Never hold a GPU while waiting on CPU steps or downloads; no keep-alive jobs or idle interactive sessions.
  - Keep CPUs and memory per GPU within the guide's per-node maximums (e.g. H100 PCIe 64 CPUs / 700 GB, L40S 64 CPUs / 250 GB per GPU); jobs blocking unused GPUs may be terminated.
- Build Bunya binaries on `--constraint=epyc3` (with `--batch=epyc3`) or without `target-cpu=native`, so they run on every node. Bunya moved to Rocky 9 in March 2026; builds from before that may need recompiling.
- **Set `TMPDIR` explicitly in every job script**: `TMPDIR=/scratch/temp/$SLURM_JOB_ID`, and refuse a `TMPDIR` that resolves into `/home`. Login-shell job scripts (`#!/bin/bash --login` or `-l`) re-read `~/.bashrc`, and a wrong `TMPDIR` there once filled a home folder and failed hundreds of array tasks. Don't rely on `~/.bashrc` getting it right.
- In jobs, put temporary and many-small-file work in `$TMPDIR` (not `/tmp`; up to 10 TB, not counted in quotas) and copy results out at the end. Set `APPTAINER_CACHEDIR`, `APPTAINER_TMPDIR` and the pip/uv/conda caches to scratch, or home fills up.
- Maintenance: second Tuesday of February, May, August and November, 9 pm Monday to 9 pm Tuesday. Jobs whose walltime would run into it stay pending.
- `sbatch --export=A=x,B=y` splits on commas. Put variables in the environment and use `--export=ALL`.
- Software comes from modules, e.g. `module load matlab/R2023b`.
- A job template that follows these rules: `job-template.slurm` next to this file.

## Where to run what

Develop on `<work machine>`. Use Bunya for work on RDM data and for anything heavy: Slurm arrays over cohorts, MATLAB and other licensed reference tools, GPU work, big benchmark runs. Bring back only small results. Data stays on Bunya or RDM.

## Storage

Check quotas with `rquota`.

| Path | Quota | Use |
|---|---|---|
| `/home/<username>` | 50 GB, 1M files | Code, config, small scripts. Not purged, not backed up. Caches, temp, envs and notes do not belong here. |
| `/scratch/user/<username>` (`$SCR`) | soft limit set per user (RCC can raise it on request), 3M files | Working data: `projects/`, `cache/`, `tmp/`. Over the soft quota for two weeks blocks writes (`mmlsquota -u $USER --block-size=auto scratch:user`). |
| `/scratch/project/<project-space>` (`$PROJ`) | per project | Larger shared project space, laid out the same way under `projects/`. |
| `/QRISdata/Qxxxx` | per collection (1M files, hard limit at +10%) | RDM, long-term. Anything precious goes here. |

**Scratch purge:** files not accessed for 90 days are deleted daily on `/scratch/user` and `/scratch/project`, with no warning and no backup. `/home` is not backed up either. Keep originals on RDM or in a registry. Scratch is not for sensitive or identifiable data: keep such data there only while a job needs it.

**RDM is a write-once archive:** never submit jobs from it, stream from it or write job output or logs to it. Stage inputs to scratch once and write results once. Don't unpack archives in it, and don't rsync file trees into it: tar first.

**How an item is archived on RDM.** Each item gets its own dated folder, `/QRISdata/Qxxxx/<area>/YYYY-MM-DD-slug/`, holding:
- `README.md` beside the archives, never only inside them: what the item is, where it came from (source and repo@commit), date, who, permissions (if they differ from the project's), how the archives are split, and how to restore it. Use the data README template; the README in the scratch `data/` folder usually serves as it is.
- `CONTENTS.txt`: the file list of each archive (`tar -tvf`), so finding a file never needs the archive itself.
- `SHA256SUMS` for the archives, checked again on the RDM copy before the scratch copy is deleted.
- The archives, in sensible chunks: one per subject (or per session) for datasets, so one subject can be restored on its own; a single archive when the whole item is under about 10 GB. Plain `.tar` when the files are already compressed (`.nii.gz`, images, zips); `.tar.gz` (or `.tar.zst`) when they compress well (DICOM, text, raw arrays).
**DICOMs and other many-small-file data are always archived.** No loose DICOMs on RDM, ever, and no folders of thousands of small files: each collection has a file-count limit (see the table above), and every file counts. Normally one archive per subject (or session); one big all-in-one archive is worse, because restoring one subject means reading all of it. Keep archives, not extracted copies: when a folder and an archive of it both exist, check that the archive holds every file (by checksum) and delete the folder. Existing loose folders are repacked per subject in a job, verified file by file, and only then removed.

Never put a loose archive at the top of a collection or area. Reading a file inside an archive means reading through the archive, and on RDM a file on tape is recalled whole first, so a README or file list that exists only inside an archive is slow to reach.

## Layout (where things go)

Code in `~/code`; everything else in a project, as `data/` and `work/`; one cache folder. `$SCR` and `$PROJ` are set in `~/.bashrc` (see `bashrc-snippet.sh` next to this file).

### Projects: data and work

Every project has the same shape, on Bunya and on the person's own machines:

```
$SCR/projects/<project>/
  README.md               what the project is, status, permissions (research data only)
  data/YYYY-MM-DD-slug/   copies of data and promoted results; read-only; README required
  work/YYYY-MM-DD-slug/   one piece of work; README required
    logs/                 its job logs (jsub writes here)
    tmp/                  its temporary files between jobs; deleted when the work finishes
  env/                    the project's uv env (see "Python environments")
```

The date in a folder name is the start date (work) or the copy date (data). The slug says what it is (`2026-11-26-phantom-sweep`), not just a PR number. The README's `updated:` field is the last time anything in the folder changed.

**READMEs** start with front matter: `key: value` lines between two `---` lines, as in the notes vault. Templates are in `templates/` of the how-i-ai repo (`work-README.md`, `data-README.md`, `project-README.md`). Status words are the vault's: `active`, `waiting`, `parked`, `done`, `abandoned`. A value still in `<angle brackets>` is a placeholder and counts as unfilled.

**The project README** gives `purpose` and `status`, `permissions` when it holds research data, optionally `repos` (the repos in `~/code` it uses), and the project's lasting decisions in its text. Its `permissions:` line (the data's preset, then answers that differ) applies to every folder in the project unless a folder's README gives its own.

**`data/`** holds copies of RDM or external data, untouched, and results promoted from `work/`.
- Make it read-only straight after copying: `chmod -R a-w <dir>`.
- README fields: `what`; `source` (RDM path, URL, or the work folder that produced it plus repo@commit); `manifest` (the manifest file's name, e.g. `SHA256SUMS`, or the file list); `backup` (RDM path and date, or "not needed: copy of" the source); `updated`. Optional: `by`, `changed` (only when it changed after copying), `permissions` (only when it differs from the project's).
- Data whose preset isn't `open access` lives inside a folder only you can open. Home and user scratch are that already: RCC's data guide says they are "by default, only accessible by the user who this space belongs to" and "must not be shared with other users" ([Bunya user data guide](https://docs.hpc.rcc.uq.edu.au/guides/data/bunya-userdata-guide/)). Files inside need no `chmod` and jobs no `umask`.
- A tool that cannot write outside its input folder is an exception: say in that folder's README what it writes there.
- A data folder that is a copy of something on RDM can be deleted at any time.

**`work/`** holds one piece of work per folder: a run, a bug hunt, a parity check. A long campaign is one long-lived work folder.
- README first. Required fields: `goal`, `status`, `updated`, `kind`. `backup` (the RDM path of the promoted results) is required once the work is `consequential` and `done`. Optional: `inputs` (this project's `data/` folders, or another project's data by full path), `code` (repo@commit, scripts), `outputs`, `owner`, `permissions` (only when it differs from the project's).
- `kind` is one of two:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder whose source is this work folder and repo@commit, upload it to RDM, and record the RDM path in both READMEs.
  - **throwaway**: bug hunts, test reconstructions. Keep only the README, numbers and figures. The full result data is not uploaded.
- When the work ends, delete what isn't needed any more, once the important parts are promoted and backed up. There are no fields for what to keep or when to delete: that is the default.
- Job logs go in the work folder's `logs/`; temporary files between jobs in its `tmp/`, which `finish-work` deletes.

**Shared data** lives in one project's `data/`. Other projects point to it, by path in their README or by symlink. Never keep a second copy.

**One-offs and admin** (tidy-ups, audits, support cases) go in `$SCR/projects/admin/work/`.

**Code** lives in `~/code` clones. Never put code inside `data/`; a work folder records the repo@commit it ran.

**Project space** (`$PROJ`) uses the same shape under `$PROJ/projects/<project>/`, for anything too big for user scratch (over about 20 GB). Give the group write on `work/` and `env/` (`chmod -R g+w <dir>`; RCC's advice, 24 Nov 2026) so group members can manage it if its owner leaves (RCC does not delete departed users' data); `data/` stays read-only for everyone. Project space is open to its group, which is managed in the RDM and QRIScloud portals ([Bunya user data guide](https://docs.hpc.rcc.uq.edu.au/guides/data/bunya-userdata-guide/)). A project whose data preset isn't `open access` gets `chmod 700` on its own folder, once, and no group write; nothing inside needs its own `chmod` or `umask`. RCC's project-wide permission fixes can re-open it: after any such fix, re-check the project folder with `stat` and restore `chmod 700`.

**Moving to this layout:** all new work follows it at once. Existing campaigns move as each finishes. A move fixes every reference to the old path in the same step (scripts, job scripts and the files they source, READMEs, venv editable-install files); no link is left at the old path. If a reference can't be fixed yet, the item stays where it is.

**Check:** `check-layout.sh` (in the how-i-ai repo, `layout/`) is read-only. Its findings are serious (data or work folders with no README, `data/` folders with no `permissions:` line, folders whose line names anything but `open access` with no owner-only folder at or above them, finished consequential work with no backup) or minor (writable `data/` folders, `backup: pending`, broken links, blank or placeholder fields, unknown status or kind words, a `permissions:` line with no preset, bad folder names, old-format READMEs). Loose items at the top of `$SCR` or home are serious too: only you keep things outside the layout. Writes made on the cluster through ssh are seen only by this check, not by any hook on the work machine. `--serious` shows only the serious ones; `--count` prints their number. On Bunya:

1. Copy the scripts: `scp check-layout.sh migrate-readmes bunya:bin/`.
2. Copy `layout/bunya.conf` to `~/.config/work-layout/default.conf` on Bunya. The check runs on a compute node, whose name changes from job to job, so it reads `default.conf`.
3. Run it only in a job (it refuses to run outside Slurm). Keep one long-lived work folder for the checks, `$SCR/projects/admin/work/YYYY-MM-DD-layout-checks/`, with a README and a `check.slurm` made from the job template (`--qos=debug`, 1 CPU, 2G, 30 min, `--output` into its `logs/`, running `$HOME/bin/check-layout.sh`), and submit it with `~/bin/jsub`.

READMEs written before the front matter (`Key: value` lines under the title, with `RDM:` for the backup) are still read, and reported as `old-format`. Convert them with `migrate-readmes --apply $SCR/projects $PROJ/projects`, also in a debug job. Without `--apply` it only lists what it would change.

### Where each kind of thing goes

| Kind | Where | Notes |
|---|---|---|
| Git clones | `~/code/<repo>` (flat) | Worktrees in `~/code/.worktrees/<repo>-<branch>`; third-party read-only code in `~/code/ref/`. Never clone into scratch: the 90-day purge eats unpushed work. |
| Build targets | `$SCR/cache/<tool>/` | e.g. `CARGO_TARGET_DIR=$SCR/cache/cargo-target/<worktree>`, sccache in `$SCR/cache/sccache`; never in home. |
| Project | `$SCR/projects/<project>/` (big: `$PROJ/projects/<project>/`) | `data/`, `work/`, `env/` as above. |
| One piece of work | `projects/<p>/work/YYYY-MM-DD-slug/`; no project: `projects/admin/work/` | |
| Caches | `$SCR/cache/{apptainer,apptainer-tmp,pip,uv,huggingface,conda-pkgs,xdg,npm,pw-browsers}` | Set by the env vars in `bashrc-snippet.sh`. Safe to delete any time. |
| Python envs | one per project, built with uv from a lock file in the project's repo: `$SCR/projects/<p>/env` (big: `$PROJ/projects/<p>/env`) | Rebuildable after a purge, so scratch is fine. |
| Job logs | `<work dir>/logs/%x-%j.out`, always in the work folder the job belongs to; one-off jobs get a work folder under `projects/admin/work/` | Never `--output` into a repo, into home or into RDM. |
| Temp | in jobs `/scratch/temp/$SLURM_JOB_ID` (Slurm's `$TMPDIR`); between jobs the work folder's `tmp/`; on the login node `$SCR/tmp` | Never `~/tmp`. |
| Finished / precious | a new `data/` folder, then RDM: one dated folder per item with README, CONTENTS.txt, SHA256SUMS and the archives (see Storage) | Copy out of scratch before 90 days idle. Build the tars in the work folder's `tmp/` and delete them once the RDM copy is verified. |

Nothing loose at the top of `~`, `$SCR` or `$PROJ`. The top of `$SCR` holds only `projects/`, `cache/` (regenerable caches), `tmp/` and `README.md`; job logs go in their work folder's `logs/`. The top of `$PROJ` holds only `projects/` and `README.md`. Home holds only `code/` (repos, flat), `bin/` (your scripts), `archive/` (read-only history) if you have one, `README.md`, links to `$SCR`, `$PROJ` and RDM, and what RCC's tools make (`Desktop/` and `ondemand/` from Open OnDemand). Notes go in the project's READMEs or your notes vault, envs in `projects/<p>/env`. No git repository at the top of home: every folder under it would count as inside that repo.

**Waiting for a backup:** anything that should go to RDM but can't yet (RDM is down, the collection isn't approved yet) waits where it is, in its `data/` or work folder, with `backup: pending: <destination>, waiting on <what>` in its README. The layout check lists it as minor (`backup-pending`). Once the RDM copy is verified, update `backup:`.

**No exceptions.** Only `OWNER_KEEPS` (full paths the person keeps outside the layout on purpose, added only by the person) is never reported. An old top-level folder or link that scripts still use is loose until the scripts are fixed and it is moved or removed.

**Environment variables** (`~/.bashrc`; `bashrc-snippet.sh` has them): `SCR`, `PROJ`; `TMPDIR=/scratch/temp/$SLURM_JOB_ID` (and `APPTAINER_TMPDIR=$TMPDIR`) when that folder exists, else `TMPDIR=$SCR/tmp` and `APPTAINER_TMPDIR=$SCR/cache/apptainer-tmp`; `APPTAINER_CACHEDIR`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`, `HF_HOME`, `CONDA_PKGS_DIRS`, `XDG_CACHE_HOME`, `npm_config_cache` and `PLAYWRIGHT_BROWSERS_PATH`, all under `$SCR/cache/`. API tokens live in `~/.secrets.env` (mode 600), sourced at the end of `~/.bashrc`, never in `~/.bashrc` itself. Job scripts read these variables instead of hard-coding paths.

### Python environments

- **One env per project, built with uv** from a lock file committed to the project's repo (`uv.lock`, or a `uv pip compile --generate-hashes` requirements file under `envs/`). The repo's `envs/README.md` gives the rebuild command. Build it in a job, never on the login node.
- **Where:** `$SCR/projects/<p>/env`, several named envs as `env/<name>`. The 90-day purge may delete it; rebuild it from the lock file. Nothing precious lives in an env.
- **Rebuilding:** never run `uv venv --clear` on `env/`: the env's Python (`env/python`) and any named envs live inside it, and would be deleted. Rebuild a named env in its own folder, or remove only the files the rebuild replaces.
- **uv and cache:** keep a standalone uv binary under `$SCR/cache/tools/`. A job can fetch it again from the uv GitHub release: `curl -fsSL https://github.com/astral-sh/uv/releases/download/<ver>/uv-x86_64-unknown-linux-gnu.tar.gz | tar -xz --strip-components=1 -C <dir>`. `UV_CACHE_DIR=$SCR/cache/uv`, safe to delete. Set `UV_PYTHON_INSTALL_DIR=$SCR/projects/<p>/env/python` so the env's Python lives with it.
- **Bare `python3`** is the system `/usr/bin/python3`, in login shells and jobs alike. Scripts call their env's `bin/python` explicitly.
- **Deployed, long-lived tools** are Apptainer images built from a recipe, not envs.
- **micromamba** only when a project needs non-pip packages, with its env file in the repo and the env under the project folder.
- **No shared conda envs**, and no venvs built on another env's site-packages (`--system-site-packages`): when the base changes, every dependent breaks. If you remove an old conda install, old scripts that source its `conda.sh` or name its envs stop running; port them to a project env.

### Rules for agents

- New work goes in a new `projects/<p>/work/YYYY-MM-DD-slug/` (no project: `projects/admin/work/`), with its README written first. New data copies go in `projects/<p>/data/YYYY-MM-DD-slug/`, README written and `chmod -R a-w` done. Never create top-level folders or loose files in `~`, `$SCR` or `$PROJ`.
- Code changes go in `~/code` on `<work machine>` and get pushed (or saved as a `git bundle`) before the session ends.
- When done:
  - keep the final version, the code (in git) and the inputs; delete drafts and old copies that newer versions replaced (results of experiments are outcomes: keep them);
  - delete the caches, build targets, work folders and logs you created;
  - promote consequential results to `data/` and copy them to RDM (tar + verify);
  - set the README's `status: done`, `updated:` and `backup:` (the RDM path);
  - write in the work folder's README what remains and why.
- Anything you didn't create, or anything shared, is the person's to decide. Ask before deleting it (one OK covers a listed batch), and every `rm` names literal absolute paths.
- **Before deleting or moving anything on Bunya**, list every running and pending job (`squeue -u $USER`) and check each one's `scontrol show job -dd` (command, workdir), its batch script (`scontrol write batch_script <id> -`) and every file it sources (an `env.sh`, a venv's `activate`). Resolve variables such as `$PY`, `$VENV`, `$ENV`, `$ROOT` and `$CODE`, and any python or conda path, then grep for the target. If anything references it, skip it and report. Grepping literal paths alone is not enough: a tidy-up once deleted an env that running jobs used only through a variable in a sourced file, and the jobs crashed.
- To move a path that scripts or jobs use: fix every reference (job scripts and what they source, `$VAR` definitions, READMEs, venv editable-install files `.pth`, `__editable__*finder.py`, `direct_url.json`) in the same step as the move. Never leave a link at the old path.
- Size checks (`du`, `find`) run in a debug job, never on the login node.

## RDM collections

Collections appear under `/QRISdata/Qxxxx` when first accessed (autofs). Access comes from membership of the collection, through `Q*RW` groups for read/write.

**Each collection is for its own research project only.** It holds material related to that project: its data, research code, results and figures, and its research documents (proposals, grants, manuscripts, presentations). Not unrelated material, and never Claude or system material: no `CLAUDE.md`, memory, session transcripts, logs, dumps, settings, handover notes or machine backups. Each person manages their own contributions: a group collection is not theirs (or Claude's) to reorganise.

List the collections you use in your private file, never here: collection names and contents don't go in a public repo.

| Collection | Path | Contents | Rules |
|---|---|---|---|
| `<NAME>` | `Qxxxx` | `<what it holds>` | `<e.g. never publish; use INV2 for QSM>` |

## Known problems

- RDM reads can stall on tape recall, and jobs exit 75. Before a big array, pre-recall the inputs in a small job with `/usr/local/bin/recall_medici FILEPATH` (4 or fewer in parallel; `ls -salh` showing 0 or 512 bytes on disk means the file is on tape). Requeue what still fails. RDM access from Bunya can also be slow at xx:20–xx:40 past 08, 12, 16 and 22 h.
- RDM NFS writes can hang in D state. Skip that path and ask QRIS support.
- Interactive jobs end abruptly, and background processes started in them die too. Check worktrees, open PRs and `squeue -u $USER` for what survived.
- `module load ffmpeg` fails from zsh.

Add new problems to your private file with the date and the fix, and offer the general ones back here.

## Claude sessions on Bunya from before RCC's rule

If you ran Claude on Bunya before, `~/CLAUDE.md` and `~/.claude/` there are history only. Never start a session there.
