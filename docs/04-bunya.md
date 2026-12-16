# Bunya

*Layer: UQ and lab.*

Bunya is UQ's HPC cluster, run by RCC (Research Computing Centre). I haven't used it by hand in weeks: Claude writes, submits and checks my jobs from my work machine, and I approve the Okta login on my phone.

The full guide I give Claude is [`bunya/BUNYA.md`](../bunya/BUNYA.md): RCC's rules, jobs, storage, layout, Python environments and known problems. RCC's rules are written there once; this page only explains how the pieces fit. Use the guide from your clone of this repo, keep your own details (username, Slurm account, project space, RDM collections) in a short private `BUNYA.md`, and point to both from your `MY-COMPUTERS.md` ("For Bunya, read `~/code/how-i-ai/bunya/BUNYA.md` first, then `~/code/<private-repo>/BUNYA.md`").

## How it works

- **Claude never runs on Bunya.** RCC does not permit commercial AI agents on Bunya. Claude runs on my own machine and drives Bunya over SSH.
- **The address.** Bunya's login address is `bunya.rcc.uq.edu.au`. An entry in `~/.ssh/config` ([`bunya/ssh-config.example`](../bunya/ssh-config.example)) gives it the short name `bunya`, with your username and connection sharing, so commands can say `ssh bunya`.
- **Login without a terminal.** `bunya-connect` opens an SSH connection in the background and prints the Okta Verify number, which I approve on my phone, and the connection then serves every `ssh bunya '...'`, `scp` and `rsync` for about 12 hours. The `bunya-login` skill has the steps.
- **Every job goes through `jsub`.** A job script lives in the work folder it belongs to, states every resource, logs to that folder's `logs/` and sets its temp folder. `jsub` checks this before calling `sbatch`, and a hook stops Claude calling `sbatch` directly or using the `gpu_viz` partition. Rules in a guide are followed most of the time; a check at submission is followed every time.
- **Only the main session logs in.** Agents must not run `bunya-connect` or kill SSH processes: that drops everyone's connection. The `brief` skill puts this in every brief.
- **The human approves every login.** The helper never answers a password prompt and never approves anything by itself; it only presses Enter after I have approved the push.

## What the guide covers

- RCC's rules, copied from their documentation with the date checked: no AI on Bunya, no computing on login nodes, scheduler etiquette, the GPU partitions that are off-limits.
- How to write a job: state every resource, size from a test run, set `TMPDIR` explicitly.
- Storage: home, scratch (purged after 90 days idle), project space, RDM (below).
- The same project layout as on my machine, under `$SCR/projects/`.
- One Python environment per project, built with uv from a lock file.
- Checking running jobs before deleting or moving anything ("Before deleting or moving anything" is the one detailed description).
- Known problems and their fixes, each with a date.

## RDM

UQ's Research Data Manager (RDM) collections are long-term storage for research data, mounted on Bunya under `/QRISdata/Qxxxx`. The rules Claude follows for them (one research project per collection, write-once archives, how an item is packed and checked, tape recall) are in the guide: "Storage", "RDM collections" and "Known problems".

In your private `BUNYA.md`, keep a table of the collections you use: the collection name, its `Qxxxx` path, what it holds, and any rules specific to it (for example, data that must never be published, or a site map that must stay private). Collection names and contents don't go in a public repo.

## Files

| File | What it is |
|---|---|
| [`bunya/BUNYA.md`](../bunya/BUNYA.md) | The guide |
| [`bunya/bunya-connect`](../bunya/bunya-connect), [`bunya/bunya-askpass`](../bunya/bunya-askpass) | Login helper for use without a terminal |
| [`bunya/ssh-config.example`](../bunya/ssh-config.example) | SSH config block |
| [`bunya/bashrc-snippet.sh`](../bunya/bashrc-snippet.sh) | Scratch, temp and cache settings for Bunya's `~/.bashrc` |
| [`bunya/job-template.slurm`](../bunya/job-template.slurm) | A job script that follows the guide |
| [`bunya/jsub`](../bunya/jsub) | Submits a job only if it follows the guide, and records it in the work folder's `logs/` |
| [`bunya/require-jsub`](../bunya/require-jsub) | Claude Code hook on the work machine that blocks `sbatch` over ssh, so every job goes through jsub, and `srun`/`salloc` on `gpu_viz` or the `viz` QoS |
| [`layout/bunya.conf`](../layout/bunya.conf) | Layout check config for Bunya (save as `~/.config/work-layout/default.conf` there) |
