#!/usr/bin/env bash
# shellcheck disable=SC2015  # ok and bad always succeed, so A && ok || bad is safe
# Tests for layout/check-layout.sh and layout/migrate-readmes, on a small
# fixture tree in a temporary folder. Run from anywhere: tests/run.sh
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
check=$repo/layout/check-layout.sh
migrate=$repo/layout/migrate-readmes
# In /tmp itself (open to all), so no folder above the fixture is owner-only.
tmp=$(mktemp -d /tmp/how-i-ai-tests.XXXXXX)
chmod 755 "$tmp"
trap 'chmod -R u+w "$tmp"; rm -rf "$tmp"' EXIT
fail=0
ok()  { echo "ok    $1"; }
bad() { echo "FAIL  $1"; fail=1; }
expect() { # name expected actual
    if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected $2, got $3)"; fi
}

root=$tmp/projects
mkdir -p "$root/open/work" "$root/open/data" "$root/secret/work"

cat > "$root/open/README.md" <<'X'
---
purpose: test project
status: active
permissions: open access
---
X
cat > "$root/secret/README.md" <<'X'
---
purpose: private test project
status: active
permissions: group only; Q5 yes
---
X

# Old-format work README (should convert).
mkdir "$root/open/work/2026-01-01-old"
cat > "$root/open/work/2026-01-01-old/README.md" <<'X'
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
mkdir "$root/open/work/2026-01-02-new"
cat > "$root/open/work/2026-01-02-new/README.md" <<'X'
---
goal: a new analysis
status: active
updated: 2026-01-02
---
# 2026-01-02-new
X

# Done + consequential with no backup: serious (no-backup).
mkdir "$root/open/work/2026-01-03-done"
cat > "$root/open/work/2026-01-03-done/README.md" <<'X'
---
goal: a finished analysis
status: done
updated: 2026-01-04
kind: consequential
---
X

# Writable data folder with a complete README: minor (data-writable).
mkdir "$root/open/data/2026-01-01-copy"
cat > "$root/open/data/2026-01-01-copy/README.md" <<'X'
---
what: a copy
source: somewhere
manifest: SHA256SUMS
backup: 'not needed: copy of somewhere'
updated: 2026-01-01
---
X

# Work folder with no README: serious (no-readme).
mkdir "$root/open/work/2026-01-05-bare"

# Project with group-only data and no owner-only folder above its data: serious (private-open).
# Its work folder is closed, but that no longer counts: the project's top folder is checked.
mkdir "$root/secret/work/2026-01-01-private"
cat > "$root/secret/work/2026-01-01-private/README.md" <<'X'
---
goal: private work
status: active
updated: 2026-01-01
kind: throwaway
---
X
chmod 755 "$root/secret"
chmod 700 "$root/secret/work/2026-01-01-private"

export CHECK_LAYOUT_CONF=/dev/null
expect "serious count" 3 "$("$check" --count "$root")"
out=$("$check" "$root")
for kind in no-readme no-backup private-open; do
    grep -q "^serious	$kind	" <<<"$out" && ok "reports $kind" || bad "reports $kind"
done
grep -q "^minor	data-writable	" <<<"$out" && ok "a writable data folder is minor" || bad "a writable data folder is minor"
grep -q "^minor	missing-field	.*2026-01-02-new/README.md	kind" <<<"$out" && ok "missing kind is minor" || bad "missing kind is minor"
grep -q "^minor	old-format	" <<<"$out" && ok "old format reported" || bad "old format reported"
if "$check" --serious "$root" | grep -q "^minor"; then bad "--serious hides minor"; else ok "--serious hides minor"; fi
# The project's top folder owner-only: closed, and nothing inside it is checked.
chmod 700 "$root/secret"; chmod 755 "$root/secret/work/2026-01-01-private"
expect "owner-only project top closes it" 2 "$("$check" --count "$root")"
# Or a folder above it owner-only (a home or user scratch).
chmod 755 "$root/secret"; chmod 700 "$root"
expect "owner-only folder above closes it" 2 "$("$check" --count "$root")"
chmod 755 "$root"

# Settings are found by host name, else default.conf.
confdir=$tmp/conf; mkdir "$confdir"
printf 'ROOTS=("%s")\n' "$root" > "$confdir/default.conf"
expect "default.conf used" 3 "$(env -u CHECK_LAYOUT_CONF CHECK_LAYOUT_CONF_DIR="$confdir" "$check" --count)"

# Migration converts old READMEs and is idempotent.
"$migrate" --apply "$root" >/dev/null
f=$root/open/work/2026-01-01-old/README.md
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


# Old settings (no longer read), links, a pending backup, a project's previews and a cluster home.
s2=$tmp/scr; r2=$s2/projects; h2=$tmp/home
mkdir -p "$h2/oldenv" "$s2/old/stuff" "$s2/cache" "$r2/p/notes" "$r2/p/work/2026-01-01-pend" "$r2/old" "$r2/.hidden" \
    "$r2/p/previews/site" "$r2/q/previews/site" "$r2/n" "$h2/code" "$h2/stray" "$h2/.git"
printf -- '---\npurpose: p\nstatus: active\npermissions: open access\nrepos: repo-a, repo-b\n---\n' > "$r2/p/README.md"
printf -- '---\npurpose: q\nstatus: active\npermissions: open access\n---\n' > "$r2/q/README.md"
printf -- '---\npurpose: n\nstatus: active\n---\n' > "$r2/n/README.md"
# A project with no research data has no permissions line; a data folder still needs one.
mkdir -p "$r2/n/data/2026-01-01-nop" "$r2/n/data/2026-01-01-own" "$r2/p/data/2026-01-01-inh" "$r2/t"
printf -- '---\npurpose: t\nstatus: done\npermissions: <preset>\n---\n' > "$r2/t/README.md"
dr='what: w\nsource: s\nmanifest: m\nbackup: not needed: copy of s\nupdated: 2026-01-01\n'
printf -- "---\n${dr}---\n" > "$r2/n/data/2026-01-01-nop/README.md"
printf -- "---\n${dr}permissions: open access\n---\n" > "$r2/n/data/2026-01-01-own/README.md"
printf -- "---\n${dr}---\n" > "$r2/p/data/2026-01-01-inh/README.md"
# Presets: one with notes after it, one undecided, one derived only, and two removed presets.
mkdir -p "$r2/o" "$r2/k" "$r2/d" "$r2/v" "$r2/u"
printf -- '---\npurpose: o\nstatus: active\npermissions: Open access; Q15 cite the paper\n---\n' > "$r2/o/README.md"
printf -- '---\npurpose: k\nstatus: active\npermissions: ask (agreement being checked)\n---\n' > "$r2/k/README.md"
printf -- '---\npurpose: d\nstatus: active\npermissions: derived only; Q13 defaced\n---\n' > "$r2/d/README.md"
printf -- '---\npurpose: v\nstatus: active\npermissions: private (mail and audits)\n---\n' > "$r2/v/README.md"
printf -- '---\npurpose: u\nstatus: active\npermissions: consortium data; Q2 yes\n---\n' > "$r2/u/README.md"
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-01\nkind: consequential\nbackup: pending: RDM\n---\n' > "$r2/p/work/2026-01-01-pend/README.md"
printf '| name | unit |\n' > "$r2/p/previews/README.md"
touch "$r2/stray.txt" "$r2/README.md" "$r2/p/previews/loose.html"
ln -s "$r2/p" "$r2/compat"
mkdir "$r2/p/work/2026-01-01-pend/inputs"
ln -s "$r2/p/README.md" "$r2/p/work/2026-01-01-pend/inputs/working"
ln -s "$r2/p/gone" "$r2/p/work/2026-01-01-pend/inputs/broken"
cat > "$tmp/c2.conf" <<X
ROOTS=("$r2")
TOP_CHECKS=("$s2|projects cache tmp README.md")
TOP_ALLOWED="projects outbox"
SCRATCH_DIRS=("$s2/scratch-large")
TOP_LEGACY="old:2999-01-01 older:2000-01-01 oldenv:2999-01-01"
HOME_ROOT="$h2"
HOME_ALLOWED="code"
X
out2=$(CHECK_LAYOUT_CONF=$tmp/c2.conf "$check")
expect "roots + loose items serious count" 12 "$(CHECK_LAYOUT_CONF=$tmp/c2.conf "$check" --count)"
grep -q "^minor	backup-pending	.*2026-01-01-pend	.*pending" <<<"$out2" && ok "a pending backup is minor" || bad "a pending backup is minor"
grep -q "no-backup	.*2026-01-01-pend" <<<"$out2" && bad "a pending backup is not no-backup" || ok "a pending backup is not no-backup"
grep -q "/inputs/working" <<<"$out2" && bad "a working link in a work folder passes" || ok "a working link in a work folder passes"
grep -q "^minor	broken-link	.*/inputs/broken	" <<<"$out2" && ok "a broken link is reported" || bad "a broken link is reported"
grep -q "^serious	loose-top	$r2/stray.txt	" <<<"$out2" && ok "a stray file at a root's top is loose" || bad "a stray file at a root's top is loose"
grep -q "^serious	loose-top	$r2/.hidden	" <<<"$out2" && ok "a hidden folder at a root's top is loose" || bad "a hidden folder at a root's top is loose"
grep -q "^serious	loose-top	$r2/compat	a link -> " <<<"$out2" && ok "a link at a root's top is loose" || bad "a link at a root's top is loose"
grep -q "$r2/README.md" <<<"$out2" && bad "README.md at a root's top passes" || ok "README.md at a root's top passes"
grep -q "no-project-readme	$r2/old	" <<<"$out2" && ok "a folder at a root's top is a project" || bad "a folder at a root's top is a project"
grep -q "private-open	$r2/old	" <<<"$out2" && bad "a project with no README needs no closed folder" || ok "a project with no README needs no closed folder"
grep -q "$r2/n/README.md" <<<"$out2" && bad "no permissions line is no finding by itself" || ok "no permissions line is no finding by itself"
grep -q "private-open	$r2/n	" <<<"$out2" && bad "no permissions line needs no closed folder" || ok "no permissions line needs no closed folder"
grep -q "^serious	no-permissions	$r2/n/data/2026-01-01-nop	" <<<"$out2" && ok "a data folder with no permissions line anywhere" || bad "a data folder with no permissions line anywhere"
grep -q "no-permissions	$r2/n/data/2026-01-01-own	" <<<"$out2" && bad "a data folder with its own line passes" || ok "a data folder with its own line passes"
grep -q "no-permissions	$r2/p/data/2026-01-01-inh	" <<<"$out2" && bad "a data folder inherits its project's line" || ok "a data folder inherits its project's line"
grep -q "^minor	unfilled-field	$r2/t/README.md	permissions" <<<"$out2" && ok "a placeholder permissions line is unfilled" || bad "a placeholder permissions line is unfilled"
grep -q "private-open	$r2/[pq]	" <<<"$out2" && bad "open access needs no closed folder" || ok "open access needs no closed folder"
grep -q "private-open	$r2/o	" <<<"$out2" && bad "open access with notes needs no closed folder" || ok "open access with notes needs no closed folder"
grep -q "^serious	private-open	$r2/k	" <<<"$out2" && ok "ask keeps data closed" || bad "ask keeps data closed"
grep -q "^serious	private-open	$r2/d	" <<<"$out2" && ok "derived only keeps data closed" || bad "derived only keeps data closed"
grep -q "unknown-permissions	$r2/[okdpqn]/" <<<"$out2" && bad "presets are recognised" || ok "presets are recognised"
grep -q "^minor	unknown-permissions	$r2/v/README.md	" <<<"$out2" && ok "private is no longer a preset" || bad "private is no longer a preset"
grep -q "^minor	unknown-permissions	$r2/u/README.md	" <<<"$out2" && ok "a removed preset is unknown-permissions" || bad "a removed preset is unknown-permissions"
grep -q "^serious	private-open	$r2/u	" <<<"$out2" && ok "an unknown permissions line counts as ask" || bad "an unknown permissions line counts as ask"
grep -q "^serious	loose-top	$s2/old	" <<<"$out2" && ok "TOP_CHECKS: a stray folder is loose" || bad "TOP_CHECKS: a stray folder is loose"
grep -q "loose-top	$s2/\(cache\|projects\)	" <<<"$out2" && bad "TOP_CHECKS: allowed items pass" || ok "TOP_CHECKS: allowed items pass"
grep -q "^serious	loose-project	.*/p/notes	" <<<"$out2" && ok "a loose item in a project" || bad "a loose item in a project"
grep -q "loose-project	.*/previews" <<<"$out2" && bad "previews/ in a project is accepted" || ok "previews/ in a project is accepted"
grep -q "no-preview-readme	$r2/p/" <<<"$out2" && bad "previews/ with a README passes" || ok "previews/ with a README passes"
grep -q "^minor	no-preview-readme	$r2/q/previews	" <<<"$out2" && ok "previews/ without a README is minor" || bad "previews/ without a README is minor"
grep -q "^minor	loose-preview	$r2/p/previews/loose.html	" <<<"$out2" && ok "a loose file in previews/" || bad "a loose file in previews/"
grep -q "missing-field	.*	repos" <<<"$out2" && bad "repos is optional" || ok "repos is optional"
grep -q "^minor	old-setting	.*TOP_LEGACY" <<<"$out2" && ok "TOP_LEGACY reported as an old setting" || bad "TOP_LEGACY reported as an old setting"
grep -q "^minor	old-setting	.*TOP_ALLOWED" <<<"$out2" && ok "TOP_ALLOWED reported as an old setting" || bad "TOP_ALLOWED reported as an old setting"
grep -q "^minor	old-setting	.*SCRATCH_DIRS" <<<"$out2" && ok "SCRATCH_DIRS reported as an old setting" || bad "SCRATCH_DIRS reported as an old setting"
grep -q "legacy\|outbox\|scratch" <<<"$(cut -f2 <<<"$out2")" && bad "no legacy, outbox or scratch kinds left" || ok "no legacy, outbox or scratch kinds left"
grep -q "^serious	loose-home	.*/stray" <<<"$out2" && ok "loose item in home is serious" || bad "loose item in home is serious"
grep -q "loose-home	.*/code" <<<"$out2" && bad "allowed item in home" || ok "allowed item in home"
grep -q "^serious	loose-home	.*/home/oldenv	" <<<"$out2" && ok "a former exception in home is loose" || bad "a former exception in home is loose"
grep -q "^minor	home-git	" <<<"$out2" && ok "git repo at home" || bad "git repo at home"


# Code roots, envs and tmp/ in work folders, forbidden dot items, the owner's own items.
r3=$tmp/r3; h3=$r3/home; c3=$h3/code; w3=$r3/projects/p/work/2026-01-01-w; d3=$r3/projects/p/work/2026-01-02-d
mkdir -p "$c3/repo/.git" "$c3/wt" "$c3/stray-dir" "$c3/.worktrees" "$c3/ref" "$c3/.playwright-mcp" "$c3/mine" \
    "$w3/venv" "$w3/tmp/big" "$d3/tmp" "$h3/.venvs" "$h3/.cache" "$h3/Downloads" "$h3/loose"
touch "$c3/wt/.git" "$c3/wd.log" "$c3/CLAUDE.md" "$w3/venv/pyvenv.cfg" "$w3/tmp/big/x.nii"
printf -- '---\ngoal: g\nstatus: active\nupdated: 2026-01-01\nkind: throwaway\n---\n' > "$w3/README.md"
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-02\nkind: throwaway\n---\n' > "$d3/README.md"
printf -- '---\npurpose: p\nstatus: active\npermissions: open access\n---\n' > "$r3/projects/p/README.md"
cat > "$tmp/c3.conf" <<X
ROOTS=("$r3/projects")
HOME_ROOT="$h3"
HOME_ALLOWED="code"
HOME_DOT_FORBIDDEN=".venvs"
CODE_ROOTS=("$c3")
OWNER_KEEPS="$h3/Downloads $c3/mine"
X
out3=$(CHECK_LAYOUT_CONF=$tmp/c3.conf "$check")
has() { grep -q "$2" <<<"$out3" && ok "$1" || bad "$1"; }
hasnt() { grep -q "$2" <<<"$out3" && bad "$1" || ok "$1"; }
has "non-repo dir in code is serious" "^serious	loose-code	$c3/stray-dir	"
has "loose file in code is serious" "^serious	loose-code	$c3/wd.log	"
has "hidden item in code is reported" "^serious	loose-code	$c3/.playwright-mcp	"
hasnt "repo in code passes" "loose-code	$c3/repo	"
hasnt "worktree (.git file) passes" "loose-code	$c3/wt	"
hasnt "allowed code items pass" "loose-code	$c3/\(ref\|.worktrees\|CLAUDE.md\)	"
hasnt "owner's own item in code passes" "$c3/mine"
hasnt "tmp/ in an active work folder is accepted" "$w3/tmp"
has "tmp/ left in finished work" "^minor	tmp-left	$d3/tmp	"
has "env in a work folder" "^minor	work-env	$w3/venv	"
has "forbidden dot item in home" "^serious	loose-home	$h3/.venvs	"
hasnt "other dot items in home pass" "$h3/.cache"
has "loose item in home" "^serious	loose-home	$h3/loose	"
hasnt "owner's own item in home passes" "$h3/Downloads"
expect "code/home serious count" 5 "$(CHECK_LAYOUT_CONF=$tmp/c3.conf "$check" --count)"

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

# guard-writes hook: where Claude may write.
gw=$repo/settings/guard-writes
gh=$tmp/gwhome; ok_wf=$gh/projects/p/work/2026-01-01-ok; bare=$gh/projects/p/work/2026-01-02-bare
mkdir -p "$ok_wf" "$bare" "$gh/code/repo/.git" "$gh/code/notrepo" "$gh/Downloads"
echo '---' > "$ok_wf/README.md"
cat > "$tmp/gw.conf" <<'X'
ROOTS=("$HOME/projects")
WRITE_ALLOWED=(
  "$HOME/projects/*/work/????-??-??-*/**"
  "$HOME/projects/*/previews/*/**"
  "@repo:$HOME/code"
)
WRITE_EXCEPTIONS="$HOME/keep/**:2999-01-01"
X
export GUARD_WRITES_LOG=$tmp/gw.log
# gwrun TOOL KEY VALUE [CWD]: prints allow, ask or deny
gwrun() {
    local out rc
    out=$(python3 -c 'import json,sys; t,k,v,c=sys.argv[1:5]; print(json.dumps({"tool_name":t,"tool_input":{k:v},"cwd":c}))' \
        "$1" "$2" "$3" "${4:-$ok_wf}" | HOME=$gh GUARD_WRITES_TMP_ROOT=$tmp/faketmp CHECK_LAYOUT_CONF=${GWCONF:-$tmp/gw.conf} "$gw" 2>/dev/null); rc=$?
    if [ $rc = 2 ]; then echo deny; elif grep -q '"ask"' <<<"$out"; then echo ask; elif [ $rc = 0 ] && [ -z "$out" ]; then echo allow; else echo "error$rc"; fi
}
w() { gwrun Write file_path "$1"; }
b() { gwrun Bash command "$1" "${2:-}"; }
expect "gw: work folder" allow "$(w "$ok_wf/out.csv")"
expect "gw: scratchpad" allow "$(w "$tmp/faketmp/claude-$(id -u)/x/scratchpad/f.txt")"
expect "gw: cache" allow "$(w "$gh/.cache/x/y")"
expect "gw: inside a repo" allow "$(gwrun Edit file_path "$gh/code/repo/src/a.rs")"
expect "gw: notebook in a work folder" allow "$(gwrun NotebookEdit notebook_path "$ok_wf/a.ipynb")"
expect "gw: Downloads asks" ask "$(w "$gh/Downloads/clean.xlsx")"
expect "gw: code folder outside a repo asks" ask "$(w "$gh/code/notrepo/x.py")"
expect "gw: top of home asks" ask "$(w "$gh/notes.md")"
expect "gw: layout config asks" ask "$(w "$gh/.config/work-layout/host.conf")"
expect "gw: Claude settings asks" ask "$(gwrun Edit file_path "$gh/.claude/settings.json")"
expect "gw: /tmp refused" deny "$(w "$tmp/faketmp/out.txt")"
expect "gw: work folder without README refused" deny "$(w "$bare/out.csv")"
expect "gw: its README allowed" allow "$(w "$bare/README.md")"
expect "gw: work folder's tmp/" allow "$(w "$ok_wf/tmp/big.nii")"
expect "gw: a project's preview" allow "$(w "$gh/projects/p/previews/site/index.html")"
expect "gw: top of the projects root asks" ask "$(w "$gh/projects/notes.md")"
expect "gw: WRITE_EXCEPTIONS is no longer read" ask "$(w "$gh/keep/a.txt")"
expect "gw: relative redirect in the start folder asks" ask "$(b 'echo hi > out.txt' "$gh/code")"
expect "gw: cd into the work folder first" allow "$(b "cd $ok_wf && python x.py > log.txt 2>&1" "$gh/code")"
expect "gw: cd ~ then write" ask "$(b 'cd && touch x' "$ok_wf")"
expect "gw: mkdir in home asks" ask "$(b 'mkdir -p ~/stray/sub')"
expect "gw: cp into Downloads asks" ask "$(b 'cp -r a.csv b.csv ~/Downloads/')"
expect "gw: cp -t" ask "$(b 'cp -t ~/Downloads a.csv')"
expect "gw: unzip -l only reads" allow "$(b 'cd ~/Downloads && unzip -l a.zip | tail -1')"
expect "gw: unzip -Z1 only reads" allow "$(b 'cd ~/Downloads && unzip -Z1 a.zip')"
expect "gw: unzip extracts into the folder" ask "$(b 'cd ~/Downloads && unzip a.zip')"
{ cat "$tmp/gw.conf"; echo 'GUARD_WRITES_MODE=log'; } > "$tmp/gwlog.conf"
expect "gw log mode: outside the layout goes through" allow "$(GWCONF=$tmp/gwlog.conf w "$gh/Downloads/clean.xlsx")"
grep -q "	log	$gh/Downloads/clean.xlsx" "$GUARD_WRITES_LOG" && ok "gw log mode: recorded" || bad "gw log mode: recorded"
expect "gw log mode: Claude's settings still ask" ask "$(GWCONF=$tmp/gwlog.conf gwrun Edit file_path "$gh/.claude/settings.json")"
expect "gw log mode: /tmp still refused" deny "$(GWCONF=$tmp/gwlog.conf w "$tmp/faketmp/out.txt")"
expect "gw: tee to /tmp refused" deny "$(b "ls | tee -a $tmp/faketmp/x.log")"
expect "gw: curl -o to /tmp refused" deny "$(b "curl -sSLo $tmp/faketmp/f https://x.org/f")"
expect "gw: tar -C asks" ask "$(b 'wget -qO- https://x.org/a.tgz | tar -xz -C ~/Desktop')"
expect "gw: wget into cwd" allow "$(b 'wget https://x.org/a.tgz')"
expect "gw: git clone into the code folder" allow "$(b 'git clone https://github.com/a/b.git' "$gh/code")"
expect "gw: git clone into home asks" ask "$(b 'git clone https://github.com/a/b.git' "$gh")"
expect "gw: venv in home asks" ask "$(b 'python3 -m venv ~/.venvs/new')"
expect "gw: nbconvert beside the input asks" ask "$(b 'jupyter nbconvert --to html ~/Downloads/a.ipynb')"
expect "gw: variable target skipped" allow "$(b 'echo x > "$OUT/a"')"
expect "gw: fd number is not a target" allow "$(b 'mkdir logs 2>/dev/null; echo x >&2')"
expect "gw: rsync -t is not a target dir" allow "$(b 'rsync -avt a/ b/')"
expect "gw: scp to remote home top asks" ask "$(b 'scp out.csv cluster:')"
expect "gw: scp to a remote path" allow "$(b 'scp out.csv cluster:/scratch/x/y/')"
expect "gw: scp into a remote home folder" allow "$(b 'scp tool.sh cluster:bin/')"
expect "gw: scp to a bare remote name asks" ask "$(b 'scp tool.sh cluster:tool.sh')"
expect "gw: heredoc body is not parsed" ask "$(b "cat <<'EOF' > ~/x.md
don't > /tmp/nothing
EOF")"
nw=$gh/projects/p/work/2026-01-03-new
expect "gw: README written first in the same command" allow "$(b "mkdir -p $nw/inputs && cat > $nw/README.md <<'X'
---
X
cp ~/Downloads/a.docx $nw/inputs/")"
expect "gw: no README in the command is refused" deny "$(b "mkdir -p $nw/x && cp a $nw/x/"  "$ok_wf")"
expect "gw: bash -c is read" deny "$(b "bash -c 'echo hi > $tmp/faketmp/y'")"
expect "gw: comment is ignored" allow "$(b "# echo > $tmp/faketmp/x
ls")"
expect "gw: parse failure allows" allow "$(b 'echo "unterminated > ~/x')"
grep -q "parse-error" "$GUARD_WRITES_LOG" && ok "gw: parse failure logged" || bad "gw: parse failure logged"
grep -q "	ask	$gh/Downloads/clean.xlsx" "$GUARD_WRITES_LOG" && ok "gw: decisions logged" || bad "gw: decisions logged"
expect "gw: no config allows" allow "$(GWCONF=$tmp/none.conf w "$gh/Downloads/x")"
{ cat "$tmp/gw.conf"; echo 'GUARD_WRITES_MODE=deny'; } > "$tmp/gwdeny.conf"
expect "gw: deny mode refuses" deny "$(GWCONF=$tmp/gwdeny.conf w "$gh/Downloads/x")"
expect "gw: deny mode still allows the layout" allow "$(GWCONF=$tmp/gwdeny.conf w "$ok_wf/x")"
expect "gw: other tools ignored" allow "$(gwrun Read file_path /tmp/x)"

# claude-whoami: names the account from CLAUDE_ACCOUNTS and reads the email.
cw=$tmp/cw; mkdir -p "$cw/acct" "$cw/conf"
printf '{"oauthAccount":{"emailAddress":"me@example.org"}}' > "$cw/acct/.claude.json"
printf 'CLAUDE_ACCOUNTS="%s=work"\n' "$cw/acct" > "$cw/conf/default.conf"
line=$(CLAUDE_CONFIG_DIR=$cw/acct CLAUDE_CODE_SESSION_ID=abcdef1234 CHECK_LAYOUT_CONF_DIR=$cw/conf HOME=$cw "$repo/guards/claude-whoami")
case "$line" in "claude: work account (me@example.org) · session abcdef12 · "*) ok "claude-whoami line";; *) bad "claude-whoami line ($line)";; esac

# branch-start and branch-status: a branch's goal and status live in empty commits.
bs=$tmp/bs; mkdir -p "$bs/code"
git init -q -b main "$bs/code/r" && git -C "$bs/code/r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t BRANCH_STARTED_BY="tester"
WORKTREES_DIR="" CODE_DIR=$bs/code "$repo/branches/branch-start" --scope "parser only" r feat/a "fix the parser" >/dev/null
expect "branch-start goal commit" "Goal: fix the parser|Scope: parser only|Started by: tester" "$(git -C "$bs/code/r" log -1 --format=%B feat/a | sed '/^$/d' | paste -sd'|')"
WORKTREES_DIR=$bs/code/.worktrees CODE_DIR=$bs/code "$repo/branches/branch-start" --chat "my chat" r feat/b "add a test" >/dev/null
[ -d "$bs/code/.worktrees/r--feat-b" ] && ok "branch-start makes a worktree" || bad "branch-start makes a worktree"
grep -q 'Started by: tester, "my chat"' <<<"$(git -C "$bs/code/r" log -1 --format=%B feat/b)" && ok "branch-start names the chat" || bad "branch-start names the chat"
git -C "$bs/code/.worktrees/r--feat-b" commit -q --allow-empty -m "Status: next: write the docs"
git -C "$bs/code/r" branch -q nogoal main && git -C "$bs/code/r" commit -q --allow-empty -m "work on nogoal" 2>/dev/null
git -C "$bs/code/r" switch -q nogoal && git -C "$bs/code/r" commit -q --allow-empty -m "a change" && git -C "$bs/code/r" switch -q main
git -C "$bs/code/r" branch -q merged main
st=$(CODE_DIR=$bs/code "$repo/branches/branch-status")
grep -q "^r	feat/a	[0-9-]*	fix the parser	-$" <<<"$st" && ok "branch-status: goal, no status" || bad "branch-status: goal, no status ($st)"
grep -q "^r	feat/b	.*	add a test	next: write the docs$" <<<"$st" && ok "branch-status: latest status" || bad "branch-status: latest status"
grep -q "^r	nogoal	.*(no goal commit)" <<<"$st" && ok "branch-status: no goal commit" || bad "branch-status: no goal commit"
grep -q "	merged	" <<<"$st" && bad "branch-status skips merged branches" || ok "branch-status skips merged branches"
"$repo/branches/branch-start" r feat/a "again" >/dev/null 2>&1 && bad "branch-start refuses an existing branch" || ok "branch-start refuses an existing branch"

# guard-commands: reading the secrets file is refused; naming it is not.
gc=$repo/settings/guard-commands
gcr() { python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | HOME=/home/u "$gc" 2>/dev/null; echo $?; }
sf='.secrets''.env'
expect "guard-commands refuses cat of secrets" 2 "$(gcr "cat ~/$sf")"
expect "guard-commands refuses grep of secrets" 2 "$(gcr "grep KEY /home/u/$sf | head")"
expect "guard-commands refuses redirect from secrets" 2 "$(gcr "python3 x.py < ~/$sf")"
expect "guard-commands allows sourcing secrets" 0 "$(gcr "source ~/$sf && run")"
expect "guard-commands allows naming secrets in text" 0 "$(gcr "echo 'deny rule for ~/$sf added' >> log.md")"
expect "guard-commands lets deletes follow the person's approval" 0 "$(gcr 'rm ~/onedrive/old/a.pdf')"
printf 'BLOCKED_HOSTS=("nas-box" "10.9.8.7")\n' > "$tmp/gc.conf"
gcb() { python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | HOME=/home/u CHECK_LAYOUT_CONF=$tmp/gc.conf "$gc" 2>/dev/null; echo $?; }
expect "guard-commands refuses a blocked host from the config" 2 "$(gcb 'ssh nas-box ls')"
expect "guard-commands refuses a blocked IP from the config" 2 "$(gcb 'scp a 10.9.8.7:/x')"
expect "guard-commands allows other hosts" 0 "$(gcb 'ssh bunya ls')"

[ $fail = 0 ] && echo "all tests passed" || { echo "some tests failed"; exit 1; }
