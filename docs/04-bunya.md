# Bunya

Bunya is UQ's HPC cluster, run by RCC (Research Computing Centre). I haven't used it by hand in weeks: Claude writes, submits and checks my jobs from my work machine, and I approve the Okta login on my phone.

The full guide I give Claude is in this repo: [`bunya/BUNYA.md`](../bunya/BUNYA.md), complete, with placeholders where my own details were. This page is a summary. Copy the guide, fill it in, and point to it from your `CLAUDE.md`.

## How it works

- **Claude never runs on Bunya.** RCC does not permit commercial AI agents (such as Claude) on Bunya. Claude runs on my own machine and drives Bunya over SSH.
- **The address.** Bunya's login address is `bunya.rcc.uq.edu.au`. An entry in `~/.ssh/config` ([`bunya/ssh-config.example`](../bunya/ssh-config.example)) gives it the short name `bunya`, with your username and connection sharing, so commands can say `ssh bunya`.
- **Login without a terminal.** Bunya uses an Okta Verify push with number matching. `bunya-connect` opens an SSH master connection in the background and prints the number Okta shows. Claude tells me the number; I approve it on my phone; Claude runs `bunya-connect ok`. The connection lasts about 12 hours, and every later `ssh bunya '...'`, `scp` and `rsync` reuses it.
- **Only the main session logs in.** Agents that Claude starts must not run `bunya-connect` or kill SSH processes: that drops everyone's connection. Say this in every brief for an agent that uses Bunya.
- **The human approves every login.** The helper never answers a password prompt and never approves anything by itself; it only presses Enter after I have approved the push.

## RCC's rules I give Claude

From RCC's documentation (https://docs.hpc.rcc.uq.edu.au/). Breaking these can get jobs killed or an account suspended. Check the documentation for changes.

- No AI agents on Bunya itself, on login or compute nodes.
- No computing on login nodes, however small: only edit, list, submit and check jobs. Builds, installs, unpacking, copies to or from RDM and any script go in a job (`--qos=debug` for short tasks).
- Check job status at most once a minute; prefer `--dependency`. Don't resubmit a failed job without finding out why. If a submission is rejected, stop and report; never try other partitions, QoS or accounts to get around it.
- No recursive scans (`find`, `du`, `ls -R`) over the roots of `/scratch`, `/home` or `/QRISdata`.
- Never use the `gpu_viz` partition or the `viz` QoS: they are for onBunya desktop sessions.
- On `gpu_sxm`, only CUDA runtime 12.2 or newer, including inside containers.
- Idle GPU jobs are deleted after 4 hours of GPU idleness. Don't hold a GPU while waiting on CPU work or downloads.
- Fair share charges what you request. Size requests from a test run (`seff <jobid>`).

## What else goes in the guide

- Every job states all its resources: account, partition, QoS, CPUs, memory, time.
- Temporary files in jobs go in `/scratch/temp/$SLURM_JOB_ID`, set explicitly. Caches (Apptainer, pip, uv, Hugging Face) go on scratch, or home fills up.
- Scratch is purged: files not accessed for 90 days are deleted with no backup. Code lives in `~/code` and on GitHub; precious results go to RDM.
- The same project layout as on my machine: `$SCR/projects/<project>/{data,work,env}`. Job logs go in the work folder's `logs/`.
- One Python environment per project, built with uv from a lock file in the project's repo, in a job.
- Research data stays out of the chat: Claude works on it through scripts and reports summaries.
- Known problems and their fixes, each with a date.

## Files

| File | What it is |
|---|---|
| [`bunya/BUNYA.md`](../bunya/BUNYA.md) | The guide template |
| [`bunya/bunya-connect`](../bunya/bunya-connect), [`bunya/bunya-askpass`](../bunya/bunya-askpass) | Login helper for use without a terminal |
| [`bunya/ssh-config.example`](../bunya/ssh-config.example) | SSH config block |
| [`bunya/bashrc-snippet.sh`](../bunya/bashrc-snippet.sh) | Scratch, temp and cache settings for Bunya's `~/.bashrc` |
| [`bunya/job-template.slurm`](../bunya/job-template.slurm) | A job script that follows the rules above |
| [`layout/bunya.conf.example`](../layout/bunya.conf.example) | Layout check config for Bunya |
