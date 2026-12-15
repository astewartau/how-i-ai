---
name: submit-job
description: Submit a Slurm job on the cluster (Bunya) the right way: script in the piece of work's dated work folder, every resource stated, log in that folder's logs/, TMPDIR set, submitted with ~/bin/jsub (which checks all of this and records the job). Use whenever you are about to run sbatch or write a job script.
---

# Submit a cluster job

Direct `sbatch` is blocked; `~/bin/jsub` checks the job and then calls sbatch. Follow the cluster guide (`MY-COMPUTERS.md` says where it is) for everything else.

1. **Work folder.** The job belongs to one piece of work: `$SCR/projects/<project>/work/YYYY-MM-DD-slug/` (or the same under `$PROJ`), with its README written first (`new-work` skill). One-off jobs, such as a layout check or a tidy-up, go in a work folder under `projects/admin/work/`.
2. **Script.** Write it in that folder (or its `scripts/`), starting from `bunya/job-template.slurm` in the how-i-ai repo. It needs:
   - `#SBATCH` lines for `--account`, `--partition`, `--qos`, `--cpus-per-task`, `--mem` and `--time`, sized from a test run (`seff <jobid>`); never `gpu_viz` or the `viz` QoS;
   - `#SBATCH --output=<work folder>/logs/%x-%j.out` as an absolute path (arrays: `%x-%A_%a.out`);
   - `export TMPDIR=/scratch/temp/$SLURM_JOB_ID` near the top (or in a file the script sources);
   - inputs read from the project's `data/` folders, results written inside the work folder; nothing written to RDM or home.
3. **Check:** `ssh -o BatchMode=yes bunya '~/bin/jsub --check <script>'`. Fix whatever it lists.
4. **Submit:** `ssh -o BatchMode=yes bunya '~/bin/jsub [sbatch options] <script>'`. Options such as `--array`, `--dependency` or `--parsable` pass through to sbatch. jsub adds the job to `logs/jobs.tsv` and keeps a copy of the script as `logs/<jobid>.sbatch`.
5. **If jsub refuses,** fix the script. Never get around it (another partition, QoS or account, or sbatch by another route). If a rule seems wrong for this job, stop and ask the person.
6. **Follow up:** check status at most once a minute (or use `--dependency`); when it ends, note the job ID and outcome in the README text, and run `seff <jobid>` to size the next one.
