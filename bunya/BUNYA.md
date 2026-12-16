# Bunya and RDM

*Layer: UQ and lab.* The general rules every session follows are in `RULES.md`; this guide adds what is specific to Bunya and RDM, and is read before any Bunya work.

The guide for UQ's Bunya cluster and RDM storage. "The person" is whoever uses it: the one who approves logins and makes the decisions. Use it from your clone of this repo. Keep your own details (username, Slurm account, project space, RDM collections, project names, the machine Claude runs on) in a short private file (`BUNYA.md` in your private repo), pointed to from your `MY-COMPUTERS.md` (`SETUP.md`, "Step 7: Bunya"). Where this guide needs one of those details, it says "see your private file".

Bunya is used for heavy compute and research data. It is reached over SSH from the work machine where Claude runs (see your private file).

## Connecting

Bunya's login address is `bunya.rcc.uq.edu.au`. `bunya` is only a short name for it, defined in `~/.ssh/config` (see `ssh-config.example`); every command here relies on that entry. Each login is an Okta Verify push with number matching, which the person approves on their phone. The connection then lasts about 12 hours through an SSH master, and every `ssh -o BatchMode=yes bunya '...'`, hop to a compute node (`bun*`), `scp` and `rsync` reuses it. The `bunya-login` skill has the steps.

- RCC allows SSH multiplexing. Keep the master on this user account only and close it when done (`ssh -O exit bunya`).
- Never relay or automate MFA approval: the person approves every login.
- Only the main session may run `bunya-connect`. Agents must not start it, run `bunya-connect ok`, or `pkill` ssh processes, because that kills everyone's connection.

## Rules from RCC

Source: RCC's documentation, https://docs.hpc.rcc.uq.edu.au/. Last checked 2026-11-16. Breaking these can get jobs killed or the account suspended. Re-check the documentation from time to time and update this section with the date checked.

- **No AI agents on Bunya itself.** RCC: "Commercial LLM services … such as Claude … are not permitted on Bunya." Drive Bunya only over SSH from the work machine. Never start Claude on a Bunya login or compute node.
- **Data permissions** (`RULES.md`, "Data permissions") apply to Bunya data as anywhere.
- **Login nodes: no computing at all, however small.** Only edit, list, submit and check jobs. Builds, installs (pip, conda, R, `git clone` + cargo), untar, copies to or from RDM and any script run go in a job. Short tasks: `--qos=debug` (about 4 CPUs, 32G, 1 h). Apptainer exists only on compute nodes.
- **Scheduler etiquette.** Check status at most once a minute (prefer `--dependency`). Don't resubmit a failed job without finding out why. If a submission is rejected (account, QoS, limit), stop and report: never try other partitions, QoS or accounts. No recursive scans (`find`, `du`, `ls -R`, `rg`) over the `/scratch`, `/home` or `/QRISdata` roots; run `du` on RDM inside a job.

## This repo on Bunya

Bunya uses a clone of this repo at `~/code/how-i-ai` (clones go in `~/code` there). Clone it in a job, since login nodes run no work. `~/bin/jsub`, `~/bin/check-layout.sh` and `~/bin/layout-conf` are links into it (`bunya/jsub`, `layout/check-layout.sh`, `layout/layout-conf`). The layout-check job (below) starts with `git -C ~/code/how-i-ai pull --ff-only`, which keeps the clone current. Only the person's config is a copy: `layout/bunya.conf`, saved as `~/.config/work-layout/default.conf`.

## Jobs

- **Submit every job with `~/bin/jsub <script>`** ("This repo on Bunya"). It refuses a job unless the script is in a dated work folder with a README, every resource below is stated, the log goes to that folder's `logs/`, TMPDIR is set to `/scratch/temp/$SLURM_JOB_ID`, and no `gpu_viz` or `viz` is used. Then it calls `sbatch`, running the job in its work folder unless the job gives `--chdir`, appends the job to `logs/jobs.tsv` and keeps a copy of the script as `logs/<jobid>.sbatch`. `jsub --check <script>` only checks. On the work machine a Claude Code hook (`bunya/require-jsub`) blocks `sbatch` sent over ssh, so every job goes through jsub, and blocks `srun` or `salloc` on `gpu_viz` or the `viz` QoS. The `submit-job` skill has the steps.
- Every job states all its resources: `--account` (see your private file) `--partition --qos --cpus-per-task --mem --time`. Default walltime is 30 min; maximum 14 days on `general`, 7 days on GPU partitions. GPUs default to zero.
- QoS (checked 2026-11-16): `normal` (CPU only, 1536 CPUs per user), `debug` (1 h, 2 running / 20 submitted), `short` (12 h, 2 running / 20 submitted), `gpu` (1 week, 4 GPUs, at most 4 H100s, 4 running / 100 submitted). Arrays: at most 1000 tasks; throttle with `%n`. A group CPU quota can make big arrays queue. Check current limits in RCC's documentation.
- Fair share charges what you request, not what you use. Size requests from a test run (`seff <id>`, `jobstats <id>`). Past 15M billing minutes, jobs stop with `AssocGrpBillingMinutes`; check usage with `sshare` (usage has a 28-day half-life).
- **GPU partitions:** `gpu_cuda` (H100 PCIe, L40S, A100; 40 GB MIG slices with `--gres=gpu:1 --constraint=cuda40gb --batch=cuda40gb`), `gpu_sxm` (H100 SXM) and `gpu_rocm`, all with `--qos=gpu` (or `debug`/`short`).
  - **Never submit to `gpu_viz` or use the `viz` QoS** (sbatch, srun or salloc): they are for onBunya desktops. RCC terminates jobs there, and agents choose them because they start fastest. The L40 (not L40S) and A16 cards are only in `gpu_viz`, so they are off-limits.
  - **`gpu_sxm` only with a CUDA runtime of 12.2 or newer**, including inside containers and wheels (e.g. PyTorch cu124+). Older runtimes fault the H100 SXM and take the node out. On `Operation not permitted`, move to `gpu_cuda` or upgrade; never work around it.
  - Idle GPU jobs are deleted automatically (GPU idle for 4 h). Never hold a GPU while waiting on CPU steps or downloads; no keep-alive jobs or idle interactive sessions.
  - Keep CPUs and memory per GPU within the guide's per-node maximums (e.g. H100 PCIe 64 CPUs / 700 GB, L40S 64 CPUs / 250 GB per GPU); jobs blocking unused GPUs may be terminated.
- Build Bunya binaries on `--constraint=epyc3` (with `--batch=epyc3`) or without `target-cpu=native`, so they run on every node. Bunya runs Rocky 9: binaries built for an older system may need recompiling.
- **Set `TMPDIR` explicitly in every job script**: `TMPDIR=/scratch/temp/$SLURM_JOB_ID`, and refuse a `TMPDIR` that resolves into `/home`. Login-shell job scripts (`#!/bin/bash --login` or `-l`) re-read `~/.bashrc`, and a wrong `TMPDIR` there puts temporary files in home, which fills its quota and fails every task that writes there. Don't rely on `~/.bashrc` getting it right.
- In jobs, put temporary and many-small-file work in `$TMPDIR` (not `/tmp`; up to 10 TB, not counted in quotas) and copy results out at the end. Set `APPTAINER_CACHEDIR`, `APPTAINER_TMPDIR` and the pip/uv/conda caches to scratch, or home fills up.
- Maintenance: second Tuesday of February, May, August and November, 9 pm Monday to 9 pm Tuesday. Jobs whose walltime would run into it stay pending.
- `sbatch --export=A=x,B=y` splits on commas. Put variables in the environment and use `--export=ALL`.
- Software comes from modules, e.g. `module load matlab/R2023b`.
- A job template that follows these rules: `job-template.slurm` next to this file.
- After submitting, wait until the job has started and got past its first steps (in a chain, until the first job has finished) before moving on; the `submit-job` skill says how. Early failures otherwise block everything queued after them unnoticed.

## Where to run what

Develop on the work machine. Use Bunya for work on RDM data and for anything heavy: Slurm arrays over cohorts, MATLAB and other licensed reference tools, GPU work, big benchmark runs. Bring back only small results. Data stays on Bunya or RDM.

## Storage

Check quotas with `rquota`.

| Path | Quota | Use |
|---|---|---|
| `/home/$USER` | 50 GB, 1M files | Code, config, small scripts. Not purged, not backed up. Caches, temp, envs and notes do not belong here. |
| `/scratch/user/$USER` (`$SCR`) | soft limit set per user (RCC can raise it on request), 3M files | Working data: `projects/`, `cache/`, `tmp/`. Over the soft quota for two weeks blocks writes (`mmlsquota -u $USER --block-size=auto scratch:user`). |
| `/scratch/project/<name>` (`$PROJ`; the name: see your private file) | per project | Larger shared project space, a group folder, laid out the same way under `projects/`. |
| `/QRISdata/Qxxxx` | per collection (1M files, hard limit at +10%) | RDM, long-term. Anything precious goes here. |

**Scratch purge:** files not accessed for 90 days are deleted daily on `/scratch/user` and `/scratch/project`, with no warning and no backup. `/home` is not backed up either. Keep originals on RDM or in a registry. Any dataset may sit on scratch while work needs it; RCC's [Bunya user data guide](https://docs.hpc.rcc.uq.edu.au/guides/data/bunya-userdata-guide/) says scratch is not for keeping sensitive or identifiable data long-term, so the originals of such data live on RDM.

**RDM is a write-once archive:** never submit jobs from it, stream from it or write job output or logs to it. Stage inputs to scratch once and write results once. Don't unpack archives in it, and don't rsync file trees into it: tar first.

**How an item is archived on RDM.** Each item gets its own dated folder, `/QRISdata/Qxxxx/<area>/YYYY-MM-DD-slug/`, holding:
- `README.md` beside the archives, never only inside them: what the item is, where it came from (source and repo@commit), date, who, permissions (if they differ from the project's), how the archives are split, and how to restore it. Use the data README template; the README in the scratch `data/` folder usually serves as it is.
- `CONTENTS.txt`: the file list of each archive (`tar -tvf`), so finding a file never needs the archive itself.
- `SHA256SUMS` for the archives, checked again on the RDM copy before the scratch copy is deleted.
- The archives, in sensible chunks: one per subject (or per session) for datasets, so one subject can be restored on its own; a single archive when the whole item is under about 10 GB. Plain `.tar` when the files are already compressed (`.nii.gz`, images, zips); `.tar.gz` (or `.tar.zst`) when they compress well (DICOM, text, raw arrays).
**DICOMs and other many-small-file data are always archived.** No loose DICOMs on RDM, ever, and no folders of thousands of small files: each collection has a file-count limit (see the table above), and every file counts. Normally one archive per subject (or session); one big all-in-one archive is worse, because restoring one subject means reading all of it. Keep archives, not extracted copies: when a folder and an archive of it both exist, check that the archive holds every file (by checksum) and delete the folder. Existing loose folders are repacked per subject in a job, verified file by file, and only then removed.

Never put a loose archive at the top of a collection or area. Reading a file inside an archive means reading through the archive, and on RDM a file on tape is recalled whole first, so a README or file list that exists only inside an archive is slow to reach.

## Layout on Bunya

The layout is the one in how-i-ai `docs/03-folder-layout.md`, with the rules in `RULES.md`: code in `~/code`, everything else in a project as `data/`, `work/` and `env/`, and the same README templates. What differs on Bunya:

- **Roots.** Projects live in `$SCR/projects/<project>/`, and in `$PROJ/projects/<project>/` when they are too big for user scratch (over about 20 GB). `$SCR` and `$PROJ` are set in `~/.bashrc` (`bashrc-snippet.sh` next to this file). One-offs and admin go in `$SCR/projects/admin/work/`.
- **Personal and group folders.** Home and user scratch are yours alone: RCC's data guide says they are "by default, only accessible by the user who this space belongs to" and "must not be shared with other users" ([Bunya user data guide](https://docs.hpc.rcc.uq.edu.au/guides/data/bunya-userdata-guide/)), so any dataset may sit there while work needs it (originals of sensitive data live on RDM, as above). Project space is a group folder: its group is managed in the RDM and QRIScloud portals, and everyone in it can read and manage what is there. List `$PROJ/projects` in `GROUP_ROOTS` in the check's config so the check reports data the group may not see whose folder is still open to the group (`open-to-group`); close it with `chmod -R go-rwx`.
- **Allowed at the tops** (the check's config, `layout/bunya.conf`, lists the same). Nothing loose at the top of `~`, `$SCR` or `$PROJ`. The top of `$SCR` holds only `projects/`, `cache/` (regenerable caches), `tmp/` and `README.md`. The top of `$PROJ` holds only `projects/` and `README.md`. Home holds only `code/`, `bin/` (your scripts), `archive/` (read-only history) if you have one, `README.md`, links to `$SCR`, `$PROJ` and RDM (add their names to the home entry in the config), and what RCC's tools make (`Desktop/` and `ondemand/` from Open OnDemand); dotfiles aren't checked. `~/code` holds one folder per repo or code project, flat, plus `.worktrees/`. No git repository at the top of home: every folder under it would count as inside that repo.
- **Code** changes are made on the work machine and pushed; never clone into scratch, where the 90-day purge eats unpushed work.

### Where each kind of thing goes

| Kind | Where | Notes |
|---|---|---|
| Git clones | `~/code/<repo>` (flat) | Worktrees in `~/code/.worktrees/<repo>--<branch>`; third-party read-only code in `~/code/ref/`. |
| Build targets | `$SCR/cache/<tool>/` | e.g. `CARGO_TARGET_DIR=$SCR/cache/cargo-target/<worktree>`, sccache in `$SCR/cache/sccache`; never in home. |
| Project | `$SCR/projects/<project>/` (big: `$PROJ/projects/<project>/`) | `data/`, `work/`, `env/`. |
| One piece of work | `projects/<p>/work/YYYY-MM-DD-slug/`; no project: `projects/admin/work/` | |
| Caches | `$SCR/cache/{apptainer,apptainer-tmp,pip,uv,huggingface,conda-pkgs,xdg}` | Set by the env vars in `bashrc-snippet.sh`. Safe to delete any time. |
| Python envs | one per project, built with uv from a lock file in the project's repo: `$SCR/projects/<p>/env` (big: `$PROJ/projects/<p>/env`) | Rebuildable after a purge, so scratch is fine. Build it in a job. |
| Job logs | `<work dir>/logs/%x-%j.out`, always in the work folder the job belongs to; one-off jobs get a work folder under `projects/admin/work/` | Never `--output` into a repo, into home or into RDM. |
| Temp | in jobs `/scratch/temp/$SLURM_JOB_ID` (Slurm's `$TMPDIR`); between jobs the work folder's `tmp/`; on the login node `$SCR/tmp` | Never `~/tmp`. |
| Finished / precious | a new `data/` folder, then RDM: one dated folder per item with README, CONTENTS.txt, SHA256SUMS and the archives (see Storage) | Copy out of scratch before 90 days idle. Build the tars in the work folder's `tmp/` and delete them once the RDM copy is verified. |

### Environment variables

`~/.bashrc` (`bashrc-snippet.sh` has them): `SCR`, `PROJ`; `TMPDIR=/scratch/temp/$SLURM_JOB_ID` (and `APPTAINER_TMPDIR=$TMPDIR`) when that folder exists, else `TMPDIR=$SCR/tmp` and `APPTAINER_TMPDIR=$SCR/cache/apptainer-tmp`; `APPTAINER_CACHEDIR`, `PIP_CACHE_DIR`, `UV_CACHE_DIR`, `HF_HOME`, `CONDA_PKGS_DIRS` and `XDG_CACHE_HOME`, all under `$SCR/cache/`. API tokens live in `~/.secrets.env` (mode 600), sourced at the end of `~/.bashrc`, never in `~/.bashrc` itself. Job scripts read these variables instead of hard-coding paths.

### Python environments

- **uv:** keep a standalone uv binary under `$SCR/cache/tools/`. A job can fetch it again from the uv GitHub release: `curl -fsSL https://github.com/astral-sh/uv/releases/download/<ver>/uv-x86_64-unknown-linux-gnu.tar.gz | tar -xz --strip-components=1 -C <dir>`. Set `UV_PYTHON_INSTALL_DIR=$SCR/projects/<p>/env/python` so the env's Python lives with it. The 90-day purge may delete an env; rebuild it from the lock file.
- **Bare `python3`** is the system `/usr/bin/python3`, in login shells and jobs alike. Scripts call their env's `bin/python` explicitly.
- **No shared conda envs**, and no venvs built on another env's site-packages (`--system-site-packages`). Deployed, long-lived tools are Apptainer images built from a recipe.

### Before deleting or moving anything

- List every running and pending job (`squeue -u $USER`) and check each one's `scontrol show job -dd` (command, workdir), its batch script (`scontrol write batch_script <id> -`) and every file it sources (an `env.sh`, a venv's `activate`). Resolve variables such as `$PY`, `$VENV`, `$ENV`, `$ROOT` and `$CODE`, and any python or conda path, then grep for the target. If anything references it, skip it and report. Grepping literal paths alone is not enough: running jobs can reach a path only through a variable in a sourced file.
- Size checks (`du`, `find`) run in a debug job, never on the login node.

### Checking the layout

`check-layout.sh` (how-i-ai `layout/`) is read-only; its findings are in `docs/03-folder-layout.md`, "Checking it". Writes made on the cluster through ssh are seen only by this check, not by any hook on the work machine. The scripts and config are set up as "This repo on Bunya" says. The check runs on a compute node, whose name changes from job to job, so it reads `default.conf`. Run it only in a job (it refuses to run outside Slurm). Keep one long-lived work folder for the checks, `$SCR/projects/admin/work/YYYY-MM-DD-layout-checks/`, with a README and a `check.slurm` made from the job template (`--qos=debug`, 1 CPU, 2G, 30 min, `--output` into its `logs/`, running `git -C ~/code/how-i-ai pull --ff-only` and then `$HOME/bin/check-layout.sh`), and submit it with `~/bin/jsub`.

## RDM collections

Collections appear under `/QRISdata/Qxxxx` when first accessed (autofs). Access comes from membership of the collection, through `Q*RW` groups for read/write. How items are packed and archived is under Storage above.

- **Each collection is for its own research project only.** It holds material related to that project: its data, research code, results and figures, and its research documents (proposals, grants, manuscripts, presentations). Not unrelated material, and never Claude or system material: no `CLAUDE.md`, memory, session transcripts, logs, dumps, settings or machine backups; those belong in a private git repo or the documents folder. Before archiving an item, name the collection's project and check the item belongs to it; if it doesn't, ask. Each person manages their own contributions: a group collection is not theirs (or Claude's) to reorganise.
- **Copies to and from RDM run in a job**, never on a login node.
- **Putting data on RDM is storage**, not publishing; its `permissions:` line still applies.
- **Precious results go to RDM.** A consequential result is promoted to a project's `data/` folder, then archived to RDM, with the RDM path recorded in both READMEs.

List the collections you use in your private file, never here: collection names and contents don't go in a public repo.

| Collection | Path | Contents | Rules |
|---|---|---|---|
| `<NAME>` | `Qxxxx` | `<what it holds>` | `<e.g. never publish; which files to use>` |

## Known problems

- RDM reads can stall on tape recall, and jobs exit 75. Before a big array, pre-recall the inputs in a small job with `/usr/local/bin/recall_medici FILEPATH` (4 or fewer in parallel; `ls -salh` showing 0 or 512 bytes on disk means the file is on tape). Requeue what still fails. RDM access from Bunya can also be slow at xx:20–xx:40 past 08, 12, 16 and 22 h.
- RDM NFS writes can hang in D state. Skip that path and ask QRIS support.
- Interactive jobs end abruptly, and background processes started in them die too. Check worktrees, open PRs and `squeue -u $USER` for what survived.
- `module load ffmpeg` fails from zsh.

Add new problems to your private file with their fix, and offer the general ones back here.
