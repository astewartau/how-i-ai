#!/bin/bash
# One job in a work folder on scratch: /scratch/user/$USER/projects/<project>/work/YYYY-MM-DD-slug/
# State every resource. Size them from a test run (seff <jobid>).
# Submit it with jsub, which checks it against the rules, creates logs/ and records the job:
#   ~/bin/jsub /scratch/user/$USER/projects/<project>/work/<YYYY-MM-DD-slug>/job.slurm
# (Slurm itself does not create the log folder: a job whose log can't be opened fails without a trace.)
#SBATCH --job-name=<name>
#SBATCH --account=<your Slurm account>
#SBATCH --partition=general
#SBATCH --qos=normal
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=02:00:00
#SBATCH --output=/scratch/user/%u/projects/<project>/work/<YYYY-MM-DD-slug>/logs/%x-%j.out
# For a GPU: --partition=gpu_cuda --qos=gpu --gres=gpu:1. Never gpu_viz or the viz QoS.
set -euo pipefail

# Temp in the job's own scratch space, never in home.
export TMPDIR=/scratch/temp/$SLURM_JOB_ID
case "$(readlink -f "$TMPDIR")" in /home/*) echo "TMPDIR resolves into home; stopping" >&2; exit 1 ;; esac
export APPTAINER_TMPDIR=$TMPDIR
export APPTAINER_CACHEDIR=/scratch/user/$USER/cache/apptainer
export UV_CACHE_DIR=/scratch/user/$USER/cache/uv

# For private data (patient, UK Biobank): outputs readable by you only.
# umask 077

WORK=/scratch/user/$USER/projects/<project>/work/<YYYY-MM-DD-slug>
cd "$WORK"
# Inputs come from this project's data/ folders (read-only), never straight from RDM.
<project env>/bin/python scripts/run.py --in ../../data/<dataset> --out results/
