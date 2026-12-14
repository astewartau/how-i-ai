# For Bunya's ~/.bashrc: keep temp files and caches on scratch, so home
# (50 GB) doesn't fill up. Job scripts should still set TMPDIR themselves.
export SCR=/scratch/user/$USER
if [ -n "${SLURM_JOB_ID:-}" ] && [ -d "/scratch/temp/$SLURM_JOB_ID" ]; then
  export TMPDIR=/scratch/temp/$SLURM_JOB_ID
  export APPTAINER_TMPDIR=$TMPDIR
else
  export TMPDIR=$SCR/tmp
  export APPTAINER_TMPDIR=$SCR/cache/apptainer-tmp
fi
export APPTAINER_CACHEDIR=$SCR/cache/apptainer
export PIP_CACHE_DIR=$SCR/cache/pip
export UV_CACHE_DIR=$SCR/cache/uv
export HF_HOME=$SCR/cache/huggingface
export CONDA_PKGS_DIRS=$SCR/cache/conda-pkgs
export XDG_CACHE_HOME=$SCR/cache/xdg
mkdir -p "$SCR/tmp" "$SCR/cache" 2>/dev/null
# API tokens: keep them in ~/.secrets.env (chmod 600), never in this file.
[ -f ~/.secrets.env ] && . ~/.secrets.env
