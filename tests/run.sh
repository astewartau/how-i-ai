#!/usr/bin/env bash
# shellcheck disable=SC2015  # ok and bad always succeed, so A && ok || bad is safe
# Tests for layout/check-layout.sh and layout/migrate-readmes, on a small
# fixture tree in a temporary folder. Run from anywhere: tests/run.sh
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
check=$repo/layout/check-layout.sh
migrate=$repo/layout/migrate-readmes
tmp=$(mktemp -d)
trap 'chmod -R u+w "$tmp"; rm -rf "$tmp"' EXIT
fail=0
ok()  { echo "ok    $1"; }
bad() { echo "FAIL  $1"; fail=1; }
expect() { # name expected actual
    if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected $2, got $3)"; fi
}

root=$tmp/work
mkdir -p "$root/projects/open/work" "$root/projects/open/data" "$root/projects/secret/work"

cat > "$root/projects/open/README.md" <<'X'
---
purpose: test project
status: active
privacy: public
---
X
cat > "$root/projects/secret/README.md" <<'X'
---
purpose: private test project
status: active
privacy: private-test
---
X

# Old-format work README (should convert).
mkdir "$root/projects/open/work/2026-01-01-old"
cat > "$root/projects/open/work/2026-01-01-old/README.md" <<'X'
# 2026-01-01-old

Goal: an old analysis
  whose goal ran over two lines
Inputs: <to check>
Code: scripts here
Status: finished 2026-01-03: merged
Updated: 2026-01-03
Outputs: files here
Kind: throwaway  (consequential if any output is)
Backup: <to check>
Keep: figures
Delete: <to check>

Notes below the fields.
X

# New-format work README with a missing required field (kind): minor only.
mkdir "$root/projects/open/work/2026-01-02-new"
cat > "$root/projects/open/work/2026-01-02-new/README.md" <<'X'
---
goal: a new analysis
status: active
updated: 2026-01-02
---
# 2026-01-02-new
X

# Done + consequential with no backup: serious (no-backup).
mkdir "$root/projects/open/work/2026-01-03-done"
cat > "$root/projects/open/work/2026-01-03-done/README.md" <<'X'
---
goal: a finished analysis
status: done
updated: 2026-01-04
kind: consequential
---
X

# Writable data folder with a complete README: serious (data-writable).
mkdir "$root/projects/open/data/2026-01-01-copy"
cat > "$root/projects/open/data/2026-01-01-copy/README.md" <<'X'
---
what: a copy
source: somewhere
manifest: SHA256SUMS
backup: 'not needed: copy of somewhere'
updated: 2026-01-01
---
X

# Work folder with no README: serious (no-readme).
mkdir "$root/projects/open/work/2026-01-05-bare"

# Private project, folder readable by others: serious (private-open-perms).
mkdir "$root/projects/secret/work/2026-01-01-private"
cat > "$root/projects/secret/work/2026-01-01-private/README.md" <<'X'
---
goal: private work
status: active
updated: 2026-01-01
kind: throwaway
---
X
chmod 755 "$root/projects/secret/work/2026-01-01-private"
chmod 700 "$root/projects/secret"

export CHECK_LAYOUT_CONF=/dev/null
expect "serious count" 4 "$("$check" --count "$root")"
out=$("$check" "$root")
for kind in no-readme data-writable no-backup private-open-perms; do
    grep -q "^serious	$kind	" <<<"$out" && ok "reports $kind" || bad "reports $kind"
done
grep -q "^minor	missing-field	.*2026-01-02-new/README.md	kind" <<<"$out" && ok "missing kind is minor" || bad "missing kind is minor"
grep -q "^minor	old-format	" <<<"$out" && ok "old format reported" || bad "old format reported"
if "$check" --serious "$root" | grep -q "^minor"; then bad "--serious hides minor"; else ok "--serious hides minor"; fi

# Settings are found by host name, else default.conf.
confdir=$tmp/conf; mkdir "$confdir"
printf 'ROOTS=("%s")\n' "$root" > "$confdir/default.conf"
expect "default.conf used" 4 "$(env -u CHECK_LAYOUT_CONF CHECK_LAYOUT_CONF_DIR="$confdir" "$check" --count)"

# Migration converts old READMEs and is idempotent.
"$migrate" --apply "$root" >/dev/null
f=$root/projects/open/work/2026-01-01-old/README.md
[ "$(head -1 "$f")" = "---" ] && ok "migrated to front matter" || bad "migrated to front matter"
grep -qx "status: done" "$f" && ok "finished -> done" || bad "finished -> done"
grep -qx "kind: throwaway" "$f" && ok "kind cleaned" || bad "kind cleaned"
grep -q "^keep:\|^delete:" "$f" && bad "keep/delete dropped" || ok "keep/delete dropped"
grep -q "^Keep (from the old README): figures" "$f" && ok "real keep value kept as text" || bad "real keep value kept as text"
grep -q "Notes below the fields." "$f" && ok "body kept" || bad "body kept"
grep -qx "goal: an old analysis whose goal ran over two lines" "$f" && ok "multi-line field joined" || bad "multi-line field joined"
grep -qx "code: scripts here" "$f" && ok "fields after a multi-line one kept" || bad "fields after a multi-line one kept"
before=$(cat "$f")
expect "idempotent" "0 README(s) converted" "$("$migrate" --apply "$root" | tail -1)"
[ "$before" = "$(cat "$f")" ] && ok "second run changes nothing" || bad "second run changes nothing"
grep -q "old-format" <<<"$("$check" "$root")" && bad "no old format left" || ok "no old format left"


# Outbox items, dated legacy items, a pending backup and a cluster home.
r2=$tmp/scr; h2=$tmp/home
mkdir -p "$h2/oldenv" "$r2/old/stuff" "$r2/projects/p/work/2026-01-01-pend" "$r2/outbox/2026-01-01-unlabelled" "$r2/outbox/2026-01-02-labelled" "$r2/old" "$r2/older" "$h2/code" "$h2/stray" "$h2/.git"
printf -- '---\npurpose: p\nstatus: active\nprivacy: public\n---\n' > "$r2/projects/p/README.md"
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-01\nkind: consequential\nbackup: pending: RDM\n---\n' > "$r2/projects/p/work/2026-01-01-pend/README.md"
printf -- '---\nwhat: a tar\ndestination: RDM\nstatus: waiting\nupdated: 2026-01-02\n---\n' > "$r2/outbox/2026-01-02-labelled/README.md"
touch "$r2/outbox/loose.tar"
cat > "$tmp/c2.conf" <<X
ROOTS=("$r2")
TOP_ALLOWED="projects outbox"
TOP_LEGACY="old:2999-01-01 older:2000-01-01 oldenv:2999-01-01"
HOME_ROOT="$h2"
HOME_ALLOWED="code"
X
out2=$(CHECK_LAYOUT_CONF=$tmp/c2.conf "$check")
expect "outbox + pending serious count" 2 "$(CHECK_LAYOUT_CONF=$tmp/c2.conf "$check" --count)"
grep -q "^serious	no-backup	.*2026-01-01-pend	.*pending" <<<"$out2" && ok "pending backup is still no-backup" || bad "pending backup is still no-backup"
grep -q "^serious	no-readme	.*2026-01-01-unlabelled	outbox" <<<"$out2" && ok "unlabelled outbox item is serious" || bad "unlabelled outbox item is serious"
grep -q "labelled	" <<<"$(grep -v unlabelled <<<"$out2")" && bad "labelled outbox item passes" || ok "labelled outbox item passes"
grep -q "^minor	loose-outbox	.*loose.tar" <<<"$out2" && ok "loose file in outbox" || bad "loose file in outbox"
grep -q "^minor	legacy-top	.*/old	until 2999-01-01" <<<"$out2" && ok "legacy item before its date" || bad "legacy item before its date"
grep -q "^minor	legacy-expired	.*/older	" <<<"$out2" && ok "legacy item past its date" || bad "legacy item past its date"
grep -q "^minor	legacy-item	.*/old/stuff	inside exception old" <<<"$out2" && ok "items inside an exception are listed" || bad "items inside an exception are listed"
grep -q "^minor	loose-home	.*/stray" <<<"$out2" && ok "loose item in home" || bad "loose item in home"
grep -q "loose-home	.*/code" <<<"$out2" && bad "allowed item in home" || ok "allowed item in home"
grep -q "^minor	legacy-top	.*/home/oldenv	until" <<<"$out2" && ok "dated exception in home" || bad "dated exception in home"
grep -q "^minor	home-git	" <<<"$out2" && ok "git repo at home" || bad "git repo at home"


# jsub: submit only jobs that follow the layout and the cluster rules.
jsub=$repo/bunya/jsub
jroot=$tmp/scratch; wf=$jroot/projects/p/work/2026-01-01-run
mkdir -p "$wf" && printf -- '---\ngoal: test\nstatus: active\nupdated: 2026-01-01\nkind: throwaway\n---\n' > "$wf/README.md"
good() { cat <<X
#!/bin/bash
#SBATCH --account=acct --partition=general --qos=normal
#SBATCH --cpus-per-task=2 --mem=4G --time=00:10:00
#SBATCH --output=$wf/logs/%x-%j.out
export TMPDIR=/scratch/temp/\$SLURM_JOB_ID
echo hi
X
}
good > "$wf/job.slurm"
export JSUB_ROOTS=$jroot JSUB_SBATCH="echo Submitted batch job 4242"
"$jsub" --check "$wf/job.slurm" >/dev/null 2>&1 && ok "jsub accepts a good job" || bad "jsub accepts a good job"
"$jsub" "$wf/job.slurm" >/dev/null 2>&1
grep -q "	4242	" "$wf/logs/jobs.tsv" 2>/dev/null && [ -f "$wf/logs/4242.sbatch" ] && ok "jsub records the job" || bad "jsub records the job"
refuse() { # name script-transform
    good | sed "$2" > "$wf/bad.slurm"
    if "$jsub" --check "$wf/bad.slurm" >/dev/null 2>&1; then bad "jsub refuses $1"; else ok "jsub refuses $1"; fi
}
refuse "no account" 's/--account=acct //'
refuse "no time" 's/ --time=00:10:00//'
refuse "gpu_viz" 's/--partition=general/--partition=gpu_viz/'
refuse "no TMPDIR" '/TMPDIR/d'
refuse "TMPDIR in home" 's#TMPDIR=.*#TMPDIR=$HOME/tmp#'
refuse "log outside the work folder" "s#--output=.*#--output=$jroot/logs/%j.out#"
refuse "no output" '/--output/d'
printf 'export TMPDIR=/scratch/temp/$SLURM_JOB_ID\n' > "$wf/common.sh"
good | sed "s#^export TMPDIR=.*#source $wf/common.sh#" > "$wf/src.slurm"
"$jsub" --check "$wf/src.slurm" >/dev/null 2>&1 && ok "jsub finds TMPDIR in a sourced file" || bad "jsub finds TMPDIR in a sourced file"
good > "$jroot/loose.slurm"
"$jsub" --check "$jroot/loose.slurm" >/dev/null 2>&1 && bad "jsub refuses a script outside a work folder" || ok "jsub refuses a script outside a work folder"
"$jsub" --check --wrap="echo hi" >/dev/null 2>&1 && bad "jsub refuses --wrap" || ok "jsub refuses --wrap"
mv "$wf/README.md" "$wf/R"; "$jsub" --check "$wf/job.slurm" >/dev/null 2>&1 && bad "jsub needs a README" || ok "jsub needs a README"; mv "$wf/R" "$wf/README.md"
(cd "$wf" && "$jsub" --check --output=logs/x-%j.out job.slurm >/dev/null 2>&1) && ok "jsub accepts a relative logs/ path from the work folder" || bad "jsub accepts a relative logs/ path from the work folder"

# require-jsub hook: blocks direct sbatch on the cluster only.
hook=$repo/bunya/require-jsub
h() { python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | "$hook" 2>/dev/null; echo $?; }
expect "hook blocks ssh bunya sbatch" 2 "$(h "ssh -o BatchMode=yes bunya 'cd x && sbatch job.slurm'")"
expect "hook allows jsub" 0 "$(h "ssh -o BatchMode=yes bunya '~/bin/jsub job.slurm'")"
expect "hook ignores other commands" 0 "$(h "grep -rn sbatch .")"

[ $fail = 0 ] && echo "all tests passed" || { echo "some tests failed"; exit 1; }
