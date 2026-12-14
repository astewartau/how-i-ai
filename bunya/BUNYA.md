# Bunya and RDM

The full guide I give Claude for UQ's Bunya cluster and RDM storage. Copy it somewhere Claude can read (for example a private repo of your own guides), fill in the `<placeholders>`, and add one line to your `CLAUDE.md`: "For Bunya, read `<path>/BUNYA.md` first."

Placeholders: `<username>` (your UQ username), `<account>` (your Slurm account, from your group lead or RCC), `<project-space>` (your group's `/scratch/project` folder, if any), `<work machine>` (where Claude runs).

Bunya is used for heavy compute and research data. It is reached over SSH from `<work machine>`.

## Connecting

Bunya's login address is `bunya.rcc.uq.edu.au`. `bunya` is only a short name for it, defined in `~/.ssh/config` (see `ssh-config.example`); every command here relies on that entry. Bunya uses an Okta Verify push with number matching, so I approve each login on my phone. A connection lasts about 12 hours through an SSH master. RCC allows SSH multiplexing; keep the master on this user account only, close it when done (`ssh -O exit bunya`), and never relay or automate MFA approval.

1. Run `~/.local/bin/bunya-connect`. It prints something like `Push code 82 sent`.
2. **Tell me the code, clearly and immediately.** I choose that number on my phone. Use a push notification if I may not be watching the chat.
3. When I say I have approved it, run `bunya-connect ok`. It prints `BUNYA_SOCKET_UP`.
4. Then run everything as `ssh -o BatchMode=yes bunya '...'`. Compute nodes (`bun*`) and `rsync`/`scp` reuse the same connection.

`bunya-connect check` shows whether the connection is up. Only the main session may run `bunya-connect`. Agents must not start it, run `bunya-connect ok`, or `pkill` ssh processes, because that kills everyone's connection. Put this in every brief for an agent that uses Bunya.

## Rules from RCC

Source: RCC's documentation, https://docs.hpc.rcc.uq.edu.au/. Breaking these can get jobs killed or the account suspended. Re-check the documentation from time to time and update this section with the date checked.

- **No AI agents on Bunya itself.** RCC: commercial LLM services such as Claude are not permitted on Bunya. Drive Bunya only over SSH from `<work machine>`. Never start Claude on a Bunya login or compute node.
- **Research data stays out of the model.** Agents work on Bunya data through scripts and report aggregates. Don't print or sample record-level data about people (UK Biobank, patient or other human-participant data; anything under `/QRISdata` by default) unless I have confirmed its classification allows it.
- **Login nodes: no computing at all, however small.** Only edit, list, submit and check jobs. Builds, installs (pip, conda, R, `git clone` + cargo), untar, copies to or from RDM and any script run go in a job. Short tasks: `--qos=debug` (about 4 CPUs, 32G, 1 h). Apptainer exists only on compute nodes.
- **Scheduler etiquette.** Check status at most once a minute (prefer `--dependency`). Don't resubmit a failed job without finding out why. If a submission is rejected (account, QoS, limit), stop and report: never try other partitions, QoS or accounts. No recursive scans (`find`, `du`, `ls -R`, `rg`) over the `/scratch`, `/home` or `/QRISdata` roots; run `du` on RDM inside a job.

## Jobs

- Every job states all its resources: `--account=<account> --partition --qos --cpus-per-task --mem --time`. Default walltime is 30 min; maximum 14 days on `general`, 7 days on GPU partitions. GPUs default to zero.
- QoS: `normal` (CPU only), `debug` (1 h, 2 running / 20 submitted), `short` (12 h, 2 running / 20 submitted), `gpu` (1 week). Arrays: at most 1000 tasks; throttle with `%n`. A group CPU quota can make big arrays queue. Check current limits in RCC's documentation.
- Fair share charges what you request, not what you use. Size requests from a test run (`seff <id>`, `jobstats <id>`). Check usage with `sshare`.
- **GPU partitions:** `gpu_cuda` (H100 PCIe, L40S, A100; 40 GB MIG slices with `--gres=gpu:1 --constraint=cuda40gb --batch=cuda40gb`), `gpu_sxm` (H100 SXM) and `gpu_rocm`, all with `--qos=gpu` (or `debug`/`short`).
  - **Never submit to `gpu_viz` or use the `viz` QoS** (sbatch, srun or salloc): they are for onBunya desktops. RCC terminated jobs of mine there when agents chose them because they started fastest. The L40 (not L40S) and A16 cards are only in `gpu_viz`, so they are off-limits.
  - **`gpu_sxm` only with a CUDA runtime of 12.2 or newer**, including inside containers and wheels (e.g. PyTorch cu124+). Older runtimes fault the H100 SXM and take the node out. On `Operation not permitted`, move to `gpu_cuda` or upgrade; never work around it.
  - Idle GPU jobs are deleted automatically (GPU idle for 4 h). Never hold a GPU while waiting on CPU steps or downloads; no keep-alive jobs or idle interactive sessions.
  - Keep CPUs and memory per GPU within the guide's per-node maximums; jobs blocking unused GPUs may be terminated.
- Build Bunya binaries on `--constraint=epyc3` (with `--batch=epyc3`) or without `target-cpu=native`, so they run on every node.
- **Set `TMPDIR` explicitly in every job script**: `TMPDIR=/scratch/temp/$SLURM_JOB_ID`, and refuse a `TMPDIR` that resolves into `/home`. Login-shell job scripts (`#!/bin/bash --login`) re-read `~/.bashrc`, and a wrong `TMPDIR` there once filled home and failed hundreds of array tasks.
- In jobs, put temporary and many-small-file work in `$TMPDIR` (not `/tmp`; not counted in quotas) and copy results out at the end. Set `APPTAINER_CACHEDIR`, `APPTAINER_TMPDIR` and the pip/uv/conda caches to scratch, or home fills up.
- Maintenance: RCC announces quarterly maintenance windows. Jobs whose walltime would run into one stay pending.
- `sbatch --export=A=x,B=y` splits on commas. Put variables in the environment and use `--export=ALL`.
- A job template that follows these rules: `job-template.slurm` next to this file.

## Storage

Check quotas with `rquota`.

| Path | Use |
|---|---|
| `/home/<username>` (50 GB, 1M files) | Code, config, notes. Not purged, not backed up. Caches and temp do not belong here. |
| `/scratch/user/<username>` (`$SCR`) | Working data: `projects/`, `cache/`, `logs/`, `tmp/`, `outbox/`. Over the soft quota for two weeks blocks writes (`mmlsquota`). |
| `/scratch/project/<project-space>` (`$PROJ`) | Larger shared project space, laid out the same way under `projects/`. |
| `/QRISdata/Qxxxx` | RDM, long-term. Anything precious goes here. |

**Scratch purge:** files not accessed for 90 days are deleted daily on `/scratch/user` and `/scratch/project`, with no warning and no backup. `/home` is not backed up either. Keep originals on RDM or in a registry. Scratch is not for sensitive or identifiable data: keep such data there only while a job needs it.

**RDM is a write-once archive:** never submit jobs from it, stream from it or write job output or logs to it. Stage inputs to scratch once and write results once. Don't unpack archives in it, and don't rsync file trees into it: tar first.

## Layout (where things go)

Code in `~/code`; everything else in a project, as `data/` and `work/`; one cache folder. `$SCR` and `$PROJ` are set in `~/.bashrc` (see `bashrc-snippet.sh` next to this file).

### Projects: data and work

Every project has the same shape, on Bunya and on my own machines:

```
$SCR/projects/<project>/
  README.md               optional: what the project is, owner, status
  data/YYYY-MM-DD-slug/   copies of data and promoted results; read-only; README required
  work/YYYY-MM-DD-slug/   one piece of work; README required
  env/                    the project's uv env (see "Python environments")
```

The date is the copy or start date. The slug says what it is (`2026-11-26-phantom-sweep`), not just a PR number.

**`data/`** holds copies of RDM or external data, untouched, and results promoted from `work/`.
- Make it read-only straight after copying: `chmod -R a-w <dir>`.
- README from the data template. It says what the data is; its source (RDM path, URL, or the work folder that produced it plus repo@commit); the date; who copied or made it; the manifest (file list and checksums, or the manifest file's name); the privacy class; "unchanged since copied" or what changed; where it is backed up (RDM path and date, or "not needed: copy of RDM").
- The privacy class sets permissions. `public` and `cleared`: defaults. `patient`, `ukb` and any `private-*`: owner-only (`chmod -R go-rwx`), and jobs that write them start with `umask 077`.
- A tool that cannot write outside its input folder is an exception: say in that folder's README what it writes there.
- A data folder that is a copy of something on RDM can be deleted at any time.

**`work/`** holds one piece of work per folder: a run, a bug hunt, a parity check. A long campaign is one long-lived work folder.
- README first, from the work template. It says the goal; the inputs (this project's `data/` folders, or another project's data by full path); the code (repo@commit, scripts); the status (`running`, `finished` or `abandoned`) and the date last updated; the outputs and their kind; what to keep; when the folder can be deleted.
- Outputs are one of two kinds:
  - **consequential**: publishable, or supports a publishable figure. Promote it to a new `data/` folder whose source is this work folder and repo@commit, upload it to RDM, and record the RDM path in both READMEs.
  - **throwaway**: bug hunts, test reconstructions. Keep only the README, numbers and figures. The full result data is not uploaded.
- Job logs go in the work folder's `logs/`.

**Shared data** lives in one project's `data/`. Other projects point to it, by path in their README or by symlink. Never keep a second copy.

**One-offs and admin** (tidy-ups, audits, support cases) go in `$SCR/projects/admin/work/`.

**Code** lives in `~/code` clones. Never put code inside `data/`; a work folder records the repo@commit it ran.

**Project space** (`$PROJ`) uses the same shape under `$PROJ/projects/<project>/`, for anything too big for user scratch. Give the group write on `work/` and `env/` so group members can manage it if its owner leaves (RCC does not delete departed users' data); `data/` stays read-only for everyone. Private-data folders stay owner-only (`chmod 700`), and their job scripts start with `umask 077`. RCC's project-wide permission fixes can re-open them: after any such fix, re-check with `stat` and restore `chmod -R go-rwx`.

**Check:** `check-layout.sh` (in the how-i-ai repo, `layout/`) is read-only. It reports data and work folders with no README, READMEs missing required fields, writable `data/` folders, private-class folders with group or other bits, finished consequential work with no backup, and loose items at the top of `$SCR`. Copy it to Bunya with `scp check-layout.sh bunya:bin/` and run it only in a job; it refuses to run outside Slurm.

### Where each kind of thing goes

| Kind | Where | Notes |
|---|---|---|
| Git clones | `~/code/<repo>` (flat) | Never clone into scratch: the 90-day purge eats unpushed work. |
| Build targets | `$SCR/cache/<tool>/` | e.g. `CARGO_TARGET_DIR`; never in home. |
| Project | `$SCR/projects/<project>/` (big: `$PROJ/projects/<project>/`) | `data/`, `work/`, `env/` as above. |
| One piece of work | `projects/<p>/work/YYYY-MM-DD-slug/`; no project: `projects/admin/work/` | |
| Caches | `$SCR/cache/{apptainer,apptainer-tmp,pip,uv,huggingface,conda-pkgs,xdg}` | Set by the env vars in `bashrc-snippet.sh`. Safe to delete any time. |
| Python envs | one per project, built with uv from a lock file in the project's repo: `$SCR/projects/<p>/env` | Rebuildable after a purge, so scratch is fine. |
| Job logs | `<work dir>/logs/%x-%j.out`; ad-hoc jobs `$SCR/logs/YYYY-MM/` | Never `--output` into a repo, into home or into RDM. |
| Temp | in jobs `/scratch/temp/$SLURM_JOB_ID`; on the login node `$SCR/tmp` | Never `~/tmp`. |
| Finished / precious | a new `data/` folder, then RDM as one tar + SHA256SUMS + README per item | Copy out of scratch before 90 days idle. Stage tars in `$SCR/outbox/`. |

Nothing loose at the top of `~`, `$SCR` or `$PROJ`. The top of `$SCR` holds only `projects/`, `cache/`, `logs/`, `tmp/`, `outbox/` and `README.md`.

API tokens live in `~/.secrets.env` (mode 600), sourced at the end of `~/.bashrc`, never in `~/.bashrc` itself. Job scripts read environment variables instead of hard-coding paths.

### Python environments

- **One env per project, built with uv** from a lock file committed to the project's repo (`uv.lock`, or a `uv pip compile --generate-hashes` requirements file under `envs/`). The repo's `envs/README.md` gives the rebuild command. Build it in a job, never on the login node.
- **Where:** `$SCR/projects/<p>/env`. The 90-day purge may delete it; rebuild it from the lock file. Nothing precious lives in an env.
- **uv and cache:** keep a standalone uv binary under `$SCR/cache/tools/`. `UV_CACHE_DIR=$SCR/cache/uv`, safe to delete. Set `UV_PYTHON_INSTALL_DIR=$SCR/projects/<p>/env/python` so the env's Python lives with it.
- **Scripts call their env's `bin/python` explicitly.**
- **Deployed, long-lived tools** are Apptainer images built from a recipe, not envs.
- **micromamba** only when a project needs non-pip packages, with its env file in the repo and the env under the project folder.
- **No shared conda envs**, and no venvs built on another env's site-packages (`--system-site-packages`): when the base changes, every dependent breaks.

### Rules for agents

- New work goes in a new `projects/<p>/work/YYYY-MM-DD-slug/` (no project: `projects/admin/work/`), with its README written first. New data copies go in `projects/<p>/data/YYYY-MM-DD-slug/`, README written and `chmod -R a-w` done. Never create top-level folders or loose files in `~`, `$SCR` or `$PROJ`.
- Code changes go in `~/code` on `<work machine>` and get pushed before the session ends.
- When done:
  - delete the caches, build targets, work folders and logs you created;
  - promote consequential results to `data/` and copy them to RDM (tar + verify);
  - mark the README "finished" and fill in the RDM path;
  - list in your handover what remains and why.
- Anything you didn't create, or anything shared, is mine to decide. Deleting needs my item-by-item OK.
- **Before deleting or moving anything on Bunya**, list every running and pending job (`squeue -u $USER`) and check each one's `scontrol show job -dd` (command, workdir), its batch script (`scontrol write batch_script <id> -`) and every file it sources. Resolve variables such as `$PY`, `$VENV` and `$ROOT`, and any python or conda path, then grep for the target. If anything references it, skip it and report. Grepping literal paths alone is not enough: a tidy-up once deleted an env that running jobs used only through a variable in a sourced file, and the jobs crashed.
- To move a path someone else's scripts use: move it, leave a symlink at the old path, update the references, then remove the symlink.
- Size checks (`du`, `find`) run in a debug job, never on the login node.

## RDM collections

Collections appear under `/QRISdata/Qxxxx` when first accessed. Access comes from membership of the collection.

List the collections you use here (this file stays private once filled in):

| Collection | Path | Contents | Rules |
|---|---|---|---|
| `<NAME>` | `Qxxxx` | `<what it holds>` | `<e.g. never publish; use INV2 for QSM>` |

## Known problems

- RDM reads can stall on tape recall, and jobs exit 75. Before a big array, pre-recall the inputs in a small job with `/usr/local/bin/recall_medici FILEPATH` (4 or fewer in parallel; `ls -salh` showing 0 or 512 bytes on disk means the file is on tape). Requeue what still fails.
- RDM NFS writes can hang in D state. Skip that path and ask QRIS support.
- Interactive jobs end abruptly. Check worktrees, open PRs and `squeue -u $USER` for what survived.
- `module load ffmpeg` fails from zsh.

Add new problems here with the date and the fix.
