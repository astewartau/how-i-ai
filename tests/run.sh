#!/usr/bin/env bash
# shellcheck disable=SC2015  # ok and bad always succeed, so A && ok || bad is safe
# Tests for the scripts in this repo (layout check and config, jsub, the hooks, claude-whoami, secret-set,
# branch-start, seed-target and branch-status, and the guards with their limits and timers), on
# small fixtures in a temporary folder.
# Run from anywhere: tests/run.sh
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
check=$repo/layout/check-layout.sh
tmp=$(mktemp -d /tmp/how-i-ai-tests.XXXXXX)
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

# A README with no front matter: no fields are read.
mkdir "$root/open/work/2026-01-01-nofm"
printf '# 2026-01-01-nofm\n\nJust notes.\n' > "$root/open/work/2026-01-01-nofm/README.md"

# Work README with a missing required field (kind): minor only.
mkdir "$root/open/work/2026-01-02-new"
cat > "$root/open/work/2026-01-02-new/README.md" <<'X'
---
goal: a new analysis
status: active
updated: 2026-01-02
---
# 2026-01-02-new
X

# Done + consequential with no backup: serious (no-backup); a placeholder counts as none.
mkdir "$root/open/work/2026-01-03-done" "$root/open/work/2026-01-04-ph"
cat > "$root/open/work/2026-01-03-done/README.md" <<'X'
---
goal: a finished analysis
status: done
updated: 2026-01-04
kind: consequential
---
X
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-04\nkind: consequential\nbackup: <where>\n---\n' \
    > "$root/open/work/2026-01-04-ph/README.md"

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

# Project with group-only data in a personal root: nothing to report about where it sits.
mkdir "$root/secret/work/2026-01-01-private"
cat > "$root/secret/work/2026-01-01-private/README.md" <<'X'
---
goal: private work
status: active
updated: 2026-01-01
kind: throwaway
---
X

export CHECK_LAYOUT_CONF=/dev/null
out=$("$check" "$root")
grep -q "^serious	no-readme	$root/open/work/2026-01-05-bare	" <<<"$out" && ok "reports no-readme" || bad "reports no-readme"
grep -q "^serious	no-backup	$root/open/work/2026-01-03-done	" <<<"$out" && ok "reports no-backup" || bad "reports no-backup"
grep -q "^serious	no-backup	$root/open/work/2026-01-04-ph	" <<<"$out" && ok "a placeholder backup is no backup" || bad "a placeholder backup is no backup"
expect "--count is the number of serious lines" "$(grep -c '^serious	[^	]*	/' <<<"$out")" "$("$check" --count "$root")"
grep -q "^minor	data-writable	" <<<"$out" && ok "a writable data folder is minor" || bad "a writable data folder is minor"
grep -q "^minor	missing-field	.*2026-01-02-new/README.md	kind" <<<"$out" && ok "missing kind is minor" || bad "missing kind is minor"
grep -q "^minor	no-fields	.*2026-01-01-nofm/README.md	" <<<"$out" && ok "no front matter is no-fields" || bad "no front matter is no-fields"
if grep -q "^minor	[^	]*	/" <<<"$("$check" --serious "$root")"; then bad "--serious hides minor"; else ok "--serious hides minor"; fi
grep -q "open-to-group" <<<"$out" && bad "a personal root needs no permission check" || ok "a personal root needs no permission check"

# layout-conf: $CHECK_LAYOUT_CONF, else <host>.conf, <Slurm cluster>.conf, default.conf.
lc=$repo/layout/layout-conf
confdir=$tmp/conf; mkdir "$confdir"
printf 'ROOTS=("%s")\n' "$root" > "$confdir/default.conf"
printf 'ROOTS=("/a b" /c)\nGUARD_WRITES_MODE=log\n' > "$confdir/clus.conf"
printf 'ROOTS=(/host)\n' > "$confdir/$(hostname -s 2>/dev/null || uname -n).conf"
lcr() { env -u CHECK_LAYOUT_CONF CHECK_LAYOUT_CONF_DIR="$confdir" "$@"; }
expect "layout-conf: host first" "$confdir/$(hostname -s 2>/dev/null || uname -n).conf" "$(lcr "$lc")"
rm "$confdir/$(hostname -s 2>/dev/null || uname -n).conf"
expect "layout-conf: then the Slurm cluster" "ROOTS	/a b|ROOTS	/c|GUARD_WRITES_MODE	log" "$(lcr SLURM_CLUSTER_NAME=clus "$lc" ROOTS GUARD_WRITES_MODE NOT_SET | paste -sd'|')"
expect "layout-conf: then default.conf" "$confdir/default.conf" "$(lcr "$lc")"
CHECK_LAYOUT_CONF=$tmp/none.conf "$lc" >/dev/null && bad "layout-conf: none found" || ok "layout-conf: none found"
grep -q "no-readme	$root/open/work/2026-01-05-bare" <<<"$(lcr "$check")" && ok "the check reads default.conf" || bad "the check reads default.conf"
expect "layout-conf: CONF is the config's path" "CONF	$confdir/default.conf|ROOTS	$root" "$(lcr "$lc" CONF ROOTS | paste -sd'|')"

# A group root (GROUP_ROOTS): data the group may not see (Q3 isn't yes) needs its folder (or one
# above it) closed to the group, else open-to-group; data the group may see is fine, and a
# placeholder line takes its project's.
g=$tmp/group; mkdir -p "$g/ok" "$g/k" "$g/q3" "$g/u" "$g/n" "$g/r" "$g/ry" "$g/rc/work/2026-01-01-in" "$g/ok/work/2026-01-01-own" "$g/oa/data/2026-01-01-ph"
chmod 755 "$g"/*
pr() { printf -- '---\npurpose: x\nstatus: active\n%b---\n' "$2" > "$g/$1/README.md"; }
pr ok 'permissions: group only; Q5 yes\n'; pr k 'permissions: ask\n'; pr q3 'permissions: derived only; Q3 no, Q4 no\n'
pr u 'permissions: consortium data\n'; pr oa 'permissions: open access\n'; pr n ''
pr r 'permissions: restricted\n'; pr ry 'permissions: Restricted; Q3 yes\n'; pr rc 'permissions: restricted\n'
printf -- '---\ngoal: g\nstatus: active\nupdated: 2026-01-01\nkind: throwaway\npermissions: ethics-approved patient data; Q3 ask\n---\n' \
    > "$g/ok/work/2026-01-01-own/README.md"
printf -- '---\ngoal: g\nstatus: active\nupdated: 2026-01-01\nkind: throwaway\npermissions: group only; Q3 no\n---\n' \
    > "$g/rc/work/2026-01-01-in/README.md"
printf -- '---\nwhat: w\nsource: s\nmanifest: m\nbackup: not needed\nupdated: 2026-01-01\npermissions: <preset>\n---\n' \
    > "$g/oa/data/2026-01-01-ph/README.md"
chmod 2700 "$g/rc"  # closed to the group: the project and everything in it
printf 'GROUP_ROOTS=("%s")\n' "$g" > "$tmp/g.conf"
outg=$(CHECK_LAYOUT_CONF=$tmp/g.conf "$check")
for x in k q3 u r ok/work/2026-01-01-own; do
    grep -q "^serious	open-to-group	$g/$x	" <<<"$outg" && ok "open-to-group: $x" || bad "open-to-group: $x"
done
for x in ok n ry oa oa/data/2026-01-01-ph rc rc/work/2026-01-01-in; do
    grep -q "open-to-group	$g/$x	" <<<"$outg" && bad "fine in a group root: $x" || ok "fine in a group root: $x"
done
grep -q "open-to-group" <<<"$(CHECK_LAYOUT_CONF=/dev/null "$check" "$g")" && bad "only group roots are checked" || ok "only group roots are checked"
grep -q "^minor	unfilled-field	$g/oa/data/2026-01-01-ph/README.md	permissions (delete the line: the project's covers it)" <<<"$outg" \
    && ok "a data folder's placeholder line goes when its project has one" || bad "a data folder's placeholder line goes when its project has one"
# A group root with a space in its path, also listed in ROOTS: checked once, as a group root.
gs="$tmp/my group"; mkdir -p "$gs/r"; chmod 755 "$gs/r"
printf -- '---\npurpose: x\nstatus: active\npermissions: restricted\n---\n' > "$gs/r/README.md"
printf 'ROOTS=("%s")\nGROUP_ROOTS=("%s")\n' "$gs" "$gs" > "$tmp/gs.conf"
expect "open-to-group in a group root with a space" 1 "$(CHECK_LAYOUT_CONF=$tmp/gs.conf "$check" | grep -c "^serious	open-to-group	$gs/r	")"
# The presets table's Q3 row in docs/12 is what the check uses.
q3=$(python3 - "$repo/docs/12-data-permissions.md" "$check" <<'P'
import re, sys
rows = [[c.strip() for c in l.strip().strip("|").split("|")] for l in open(sys.argv[1]) if l.startswith("|")]
head = next(r for r in rows if "Open access" in r)
q3 = next(r for r in rows if r[0].startswith("Q3 "))
table = {h.lower(): v for h, v in zip(head[1:], q3[1:])}
block = re.search(r"PRESET_Q3=\((.*?)\n\)", open(sys.argv[2]).read(), re.S).group(1)
code = {k: v for k, v in re.findall(r'\["?([^"\]]+)"?\]=(\w+)', block) if k != "ask"}
print("same" if table == code else f"table {table} != PRESET_Q3 {code}")
P
)
expect "docs/12's Q3 row matches PRESET_Q3" same "$q3"

# Links, a pending backup, presets, a project's previews and a cluster home.
s2=$tmp/scr; r2=$s2/projects; h2=$tmp/home
mkdir -p "$s2/old/stuff" "$s2/cache" "$r2/p/notes" "$r2/p/work/2026-01-01-pend" "$r2/old" "$r2/.hidden" \
    "$r2/p/previews/site" "$r2/q/previews/site" "$r2/n" "$h2/code" "$h2/stray" "$h2/.cache"
printf -- '---\npurpose: p\nstatus: active\npermissions: open access\nrepos: repo-a, repo-b\n---\n' > "$r2/p/README.md"
printf -- '---\npurpose: q\nstatus: active\npermissions: open access\n---\n' > "$r2/q/README.md"
printf -- '---\npurpose: n\nstatus: active\n---\n' > "$r2/n/README.md"
# A project with no research data has no permissions line; a data folder still needs one.
mkdir -p "$r2/n/data/2026-01-01-nop" "$r2/n/data/2026-01-01-own" "$r2/n/data/2026-01-01-ph" "$r2/p/data/2026-01-01-inh" "$r2/t"
printf -- '---\npurpose: t\nstatus: done\npermissions: <preset>\n---\n' > "$r2/t/README.md"
dr='what: w\nsource: s\nmanifest: m\nbackup: not needed: copy of s\nupdated: 2026-01-01\n'
printf -- "---\n${dr}---\n" > "$r2/n/data/2026-01-01-nop/README.md"
printf -- "---\n${dr}permissions: open access\n---\n" > "$r2/n/data/2026-01-01-own/README.md"
printf -- "---\n${dr}permissions: <preset>\n---\n" > "$r2/n/data/2026-01-01-ph/README.md"
printf -- "---\n${dr}---\n" > "$r2/p/data/2026-01-01-inh/README.md"
# Presets: one with notes after it, one undecided, one derived only, restricted, and an unrecognised one.
mkdir -p "$r2/o" "$r2/k" "$r2/d" "$r2/r" "$r2/u"
printf -- '---\npurpose: o\nstatus: active\npermissions: Open access; Q13 cite the paper\n---\n' > "$r2/o/README.md"
printf -- '---\npurpose: k\nstatus: active\npermissions: ask (agreement being checked)\n---\n' > "$r2/k/README.md"
printf -- '---\npurpose: d\nstatus: active\npermissions: derived only; Q11 defaced\n---\n' > "$r2/d/README.md"
printf -- '---\npurpose: r\nstatus: active\npermissions: restricted; Q13 delete by 2030\n---\n' > "$r2/r/README.md"
printf -- '---\npurpose: u\nstatus: active\npermissions: consortium data; Q2 yes\n---\n' > "$r2/u/README.md"
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-01\nkind: consequential\nbackup: pending: RDM\n---\n' > "$r2/p/work/2026-01-01-pend/README.md"
printf '| name | unit |\n' > "$r2/p/previews/README.md"
touch "$r2/stray.txt" "$r2/README.md" "$r2/p/previews/loose.html" "$r2/p/work/notes.txt" "$r2/p/data/loose.csv"
ln -s "$r2/p/README.md" "$r2/p/work/link"
ln -s "$r2/p" "$r2/compat"
mkdir "$r2/p/work/2026-01-01-pend/inputs"
ln -s "$r2/p/README.md" "$r2/p/work/2026-01-01-pend/inputs/working"
ln -s "$r2/p/gone" "$r2/p/work/2026-01-01-pend/inputs/broken"
cat > "$tmp/c2.conf" <<X
ROOTS=("$r2")
TOP_CHECKS=("$s2|projects cache tmp README.md" "$h2|code|nodots" "$tmp/missing|x")
X
out2=$(HOME=$h2 CHECK_LAYOUT_CONF=$tmp/c2.conf "$check")
grep -q "^minor	backup-pending	.*2026-01-01-pend	.*pending" <<<"$out2" && ok "a pending backup is minor" || bad "a pending backup is minor"
grep -q "no-backup	.*2026-01-01-pend" <<<"$out2" && bad "a pending backup is not no-backup" || ok "a pending backup is not no-backup"
grep -q "/inputs/working" <<<"$out2" && bad "a working link in a work folder passes" || ok "a working link in a work folder passes"
grep -q "^minor	broken-link	.*/inputs/broken	" <<<"$out2" && ok "a broken link is reported" || bad "a broken link is reported"
grep -q "^serious	loose-top	$r2/stray.txt	" <<<"$out2" && ok "a stray file at a root's top is loose" || bad "a stray file at a root's top is loose"
grep -q "^serious	loose-top	$r2/.hidden	" <<<"$out2" && ok "a hidden folder at a root's top is loose" || bad "a hidden folder at a root's top is loose"
grep -q "^serious	loose-top	$r2/compat	a link -> " <<<"$out2" && ok "a link at a root's top is loose" || bad "a link at a root's top is loose"
grep -q "$r2/README.md" <<<"$out2" && bad "README.md at a root's top passes" || ok "README.md at a root's top passes"
grep -q "^serious	no-readme	$r2/old	project" <<<"$out2" && ok "a project with no README is serious" || bad "a project with no README is serious"
grep -q "$r2/n/README.md" <<<"$out2" && bad "no permissions line is no finding by itself" || ok "no permissions line is no finding by itself"
grep -q "^serious	no-permissions	$r2/n/data/2026-01-01-nop	" <<<"$out2" && ok "a data folder with no permissions line anywhere" || bad "a data folder with no permissions line anywhere"
grep -q "^serious	no-permissions	$r2/n/data/2026-01-01-ph	" <<<"$out2" && ok "a placeholder line in a data folder is no line" || bad "a placeholder line in a data folder is no line"
grep -q "^minor	unfilled-field	$r2/n/data/2026-01-01-ph/README.md	permissions (fill it in: a data folder always" <<<"$out2" && ok "a data folder's placeholder line must be filled in" || bad "a data folder's placeholder line must be filled in"
grep -q "no-permissions	$r2/n/data/2026-01-01-own	" <<<"$out2" && bad "a data folder with its own line passes" || ok "a data folder with its own line passes"
grep -q "no-permissions	$r2/p/data/2026-01-01-inh	" <<<"$out2" && bad "a data folder inherits its project's line" || ok "a data folder inherits its project's line"
grep -q "^minor	unfilled-field	$r2/t/README.md	permissions" <<<"$out2" && ok "a placeholder permissions line is unfilled" || bad "a placeholder permissions line is unfilled"
grep -q "unknown-permissions	$r2/[okdpqnr]/" <<<"$out2" && bad "presets are recognised" || ok "presets are recognised"
grep -q "^minor	unknown-permissions	$r2/u/README.md	" <<<"$out2" && ok "an unrecognised preset is unknown-permissions" || bad "an unrecognised preset is unknown-permissions"
grep -q "^serious	loose-top	$s2/old	" <<<"$out2" && ok "TOP_CHECKS: a stray folder is loose" || bad "TOP_CHECKS: a stray folder is loose"
grep -q "loose-top	$s2/\(cache\|projects\)	" <<<"$out2" && bad "TOP_CHECKS: allowed items pass" || ok "TOP_CHECKS: allowed items pass"
grep -q "^serious	no-root	$tmp/missing	TOP_CHECKS" <<<"$out2" && ok "TOP_CHECKS: a missing folder is no-root" || bad "TOP_CHECKS: a missing folder is no-root"
grep -q "^serious	loose-project	.*/p/notes	" <<<"$out2" && ok "a loose item in a project" || bad "a loose item in a project"
grep -q "loose-project	.*/previews" <<<"$out2" && bad "previews/ in a project is accepted" || ok "previews/ in a project is accepted"
grep -q "^serious	loose-project	$r2/p/work/notes.txt	" <<<"$out2" && ok "a loose file in work/ is serious" || bad "a loose file in work/ is serious"
grep -q "^serious	loose-project	$r2/p/data/loose.csv	" <<<"$out2" && ok "a loose file in data/ is serious" || bad "a loose file in data/ is serious"
grep -q "^serious	loose-project	$r2/p/work/link	a link -> " <<<"$out2" && ok "a link in work/ is loose" || bad "a link in work/ is loose"
grep -q "loose-project	$r2/p/\(work\|data\)/2026-" <<<"$out2" && bad "dated folders in work/ and data/ pass" || ok "dated folders in work/ and data/ pass"
grep -q "no-preview-readme	$r2/p/" <<<"$out2" && bad "previews/ with a README passes" || ok "previews/ with a README passes"
grep -q "^minor	no-preview-readme	$r2/q/previews	" <<<"$out2" && ok "previews/ without a README is minor" || bad "previews/ without a README is minor"
grep -q "^serious	loose-preview	$r2/p/previews/loose.html	" <<<"$out2" && ok "a loose file in previews/ is serious" || bad "a loose file in previews/ is serious"
grep -q "missing-field	.*	repos" <<<"$out2" && bad "repos is optional" || ok "repos is optional"
grep -q "^serious	loose-home	.*/stray" <<<"$out2" && ok "loose item in home is serious" || bad "loose item in home is serious"
grep -q "loose-home	.*/code" <<<"$out2" && bad "allowed item in home" || ok "allowed item in home"
grep -q "$h2/.cache" <<<"$out2" && bad "dot items in home aren't checked" || ok "dot items in home aren't checked"


# Code roots, envs and tmp/ in work folders, the owner's own items.
r3=$tmp/r3; h3=$r3/home; c3=$h3/code; w3=$r3/projects/p/work/2026-01-01-w; d3=$r3/projects/p/work/2026-01-02-d
mkdir -p "$c3/repo/.git" "$c3/wt" "$c3/stray-dir" "$c3/.worktrees" "$c3/.playwright-mcp" "$c3/mine" \
    "$w3/venv" "$w3/tmp/big" "$d3/tmp" "$h3/.cache" "$h3/Downloads" "$h3/loose" "$h3/My Stuff" "$h3/My" \
    "$r3/top/repo/.git" "$r3/top/.dot" "$r3/top/plain"
touch "$c3/wt/.git" "$c3/wd.log" "$c3/CLAUDE.md" "$w3/venv/pyvenv.cfg" "$w3/tmp/big/x.nii"
printf -- '---\ngoal: g\nstatus: active\nupdated: 2026-01-01\nkind: throwaway\n---\n' > "$w3/README.md"
printf -- '---\ngoal: g\nstatus: done\nupdated: 2026-01-02\nkind: throwaway\n---\n' > "$d3/README.md"
printf -- '---\npurpose: p\nstatus: active\npermissions: open access\n---\n' > "$r3/projects/p/README.md"
cat > "$tmp/c3.conf" <<X
ROOTS=("$r3/projects")
TOP_CHECKS=("$h3|code|nodots" "$r3/top||repos|nodots")
CODE_ROOTS=("$c3")
OWNER_KEEPS=("$h3/Downloads" "$c3/mine" "$h3/My Stuff")
X
out3=$(HOME=$h3 CHECK_LAYOUT_CONF=$tmp/c3.conf "$check")
has() { grep -q "$2" <<<"$out3" && ok "$1" || bad "$1"; }
hasnt() { grep -q "$2" <<<"$out3" && bad "$1" || ok "$1"; }
hasnt "a plain folder in code passes" "loose-code	$c3/stray-dir	"
has "loose file in code is serious" "^serious	loose-code	$c3/wd.log	"
has "hidden item in code is reported" "^serious	loose-code	$c3/.playwright-mcp	"
hasnt "repo in code passes" "loose-code	$c3/repo	"
hasnt "worktree (.git file) passes" "loose-code	$c3/wt	"
hasnt "allowed code items pass" "loose-code	$c3/\(.worktrees\|CLAUDE.md\)	"
hasnt "owner's own item in code passes" "$c3/mine"
hasnt "tmp/ in an active work folder is accepted" "$w3/tmp"
has "tmp/ left in finished work" "^minor	tmp-left	$d3/tmp	"
has "env in a work folder" "^minor	work-env	$w3/venv	"
hasnt "other dot items in home pass" "$h3/.cache"
has "loose item in home" "^serious	loose-home	$h3/loose	"
hasnt "owner's own item in home passes" "$h3/Downloads"
hasnt "owner's own item with a space passes" "$h3/My Stuff"
has "only whole OWNER_KEEPS paths count" "^serious	loose-home	$h3/My	"
hasnt "TOP_CHECKS options combine: repos" "$r3/top/repo"
hasnt "TOP_CHECKS options combine: nodots" "$r3/top/.dot"
has "TOP_CHECKS options combine: a plain folder is still loose" "^serious	loose-top	$r3/top/plain	"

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
printf '#!/bin/sh\nprintf "%%s\\n" "$@" > "%s"\necho Submitted batch job 4242\n' "$tmp/sbatch-args" > "$tmp/sbatch"; chmod +x "$tmp/sbatch"
export JSUB_ROOTS=$jroot JSUB_SBATCH=$tmp/sbatch
"$jsub" --check "$wf/job.slurm" >/dev/null 2>&1 && ok "jsub accepts a good job" || bad "jsub accepts a good job"
(cd "$tmp" && "$jsub" "$wf/job.slurm" >/dev/null 2>&1)
grep -q "	4242	" "$wf/logs/jobs.tsv" 2>/dev/null && [ -f "$wf/logs/4242.sbatch" ] && ok "jsub records the job" || bad "jsub records the job"
grep -qx -- "--chdir=$wf" "$tmp/sbatch-args" && ok "jsub runs the job in its work folder" || bad "jsub runs the job in its work folder"
"$jsub" --chdir="$jroot" "$wf/job.slurm" >/dev/null 2>&1
[ "$(grep -c -- --chdir "$tmp/sbatch-args")" = 1 ] && grep -qx -- "--chdir=$jroot" "$tmp/sbatch-args" && ok "jsub keeps the job's own --chdir" || bad "jsub keeps the job's own --chdir"
"$jsub" --check --chdir=/home/x "$wf/job.slurm" >/dev/null 2>&1 && bad "jsub refuses a --chdir in home" || ok "jsub refuses a --chdir in home"
"$jsub" --check --chdir=/QRISdata/Q0000 "$wf/job.slurm" >/dev/null 2>&1 && bad "jsub refuses a --chdir on RDM" || ok "jsub refuses a --chdir on RDM"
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
(cd "$tmp" && "$jsub" --check --output=logs/x-%j.out "$wf/job.slurm" >/dev/null 2>&1) && ok "jsub counts a relative logs/ path from the work folder" || bad "jsub counts a relative logs/ path from the work folder"
(cd "$wf" && "$jsub" --check --chdir="$jroot" --output=logs/x-%j.out job.slurm >/dev/null 2>&1) && bad "jsub counts a relative log path from the job's --chdir" || ok "jsub counts a relative log path from the job's --chdir"

# require-jsub hook: reads only the command sent to the cluster over ssh.
hook=$repo/bunya/require-jsub
h() { python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | "$hook" 2>/dev/null; echo $?; }
expect "hook blocks ssh bunya sbatch" 2 "$(h "ssh -o BatchMode=yes bunya 'cd x && sbatch job.slurm'")"
expect "hook blocks sbatch through user@ and bash -lc" 2 "$(h "ssh -i key u@bunya bash -lc 'sbatch job.slurm'")"
expect "hook allows jsub" 0 "$(h "ssh -o BatchMode=yes bunya '~/bin/jsub job.slurm'")"
expect "hook ignores other commands" 0 "$(h "grep -rn sbatch .")"
expect "hook allows a local commit message naming both" 0 "$(h "git commit -m 'ssh bunya and sbatch are blocked'")"
expect "hook allows a remote grep for sbatch" 0 "$(h "ssh bunya 'grep -rn sbatch ~/code'")"
expect "hook allows ssh to another host" 0 "$(h "ssh other 'sbatch job.slurm'")"
expect "hook blocks srun -p gpu_viz" 2 "$(h "ssh bunya 'srun -p gpu_viz --pty bash'")"
expect "hook blocks salloc --qos=viz" 2 "$(h "ssh bunya salloc --partition=gpu_cuda --qos=viz")"
expect "hook allows srun on gpu_cuda" 0 "$(h "ssh bunya 'srun --partition=gpu_cuda --qos=gpu hostname'")"
expect "hook allows sbatch --version" 0 "$(h "ssh bunya 'sbatch --version'")"
expect "hook allows sbatch -h" 0 "$(h "ssh bunya sbatch -h")"
expect "hook allows command -v sbatch" 0 "$(h "ssh bunya 'command -v sbatch'")"
expect "hook blocks sbatch with a script and --version" 2 "$(h "ssh bunya 'sbatch --version job.slurm'")"
expect "hook blocks sbatch reading stdin" 2 "$(h "ssh bunya 'sbatch < job.slurm'")"
expect "hook blocks sbatch after command -v" 2 "$(h "ssh bunya 'command -v sbatch && sbatch job.slurm'")"
expect "hook blocks command sbatch" 2 "$(h "ssh bunya 'command sbatch job.slurm'")"
viz=$(python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "ssh bunya srun -p gpu_viz hostname" | { "$hook" 2>&1 >/dev/null || true; } | sed "s/^require-jsub: //")
good | sed 's/--partition=general/--partition=gpu_viz/' > "$wf/viz.slurm"
grep -qF -- "- $viz" <<<"$("$jsub" --check "$wf/viz.slurm" 2>&1)" && ok "jsub and the hook give the same viz reason" || bad "jsub and the hook give the same viz reason ($viz)"
expect "hook blocks sbatch behind until" 2 "$(h "ssh bunya 'until sbatch job.slurm; do sleep 60; done'")"
expect "hook blocks sbatch behind while !" 2 "$(h "ssh bunya 'while ! sbatch job.slurm; do sleep 60; done'")"
expect "hook blocks sbatch in a heredoc to bash -s" 2 "$(h "ssh bunya bash -s <<'EOF'
cd x
sbatch job.slurm
EOF")"
expect "hook blocks sbatch in a heredoc to the login shell" 2 "$(h "ssh -T bunya <<EOF
sbatch job.slurm
EOF")"
expect "hook allows jsub in a heredoc" 0 "$(h "ssh bunya bash -s <<'EOF'
~/bin/jsub job.slurm
EOF")"
expect "hook allows a heredoc written to a file there" 0 "$(h "ssh bunya 'cat > run.sh' <<'EOF'
sbatch job.slurm
EOF")"
expect "hook allows a local heredoc naming sbatch" 0 "$(h "cat > notes.md <<'EOF'
ssh bunya sbatch job.slurm
EOF")"

# guard-writes hook: where Claude may write.
gw=$repo/settings/guard-writes
gh=$tmp/gwhome; ok_wf=$gh/projects/p/work/2026-01-01-ok; bare=$gh/projects/p/work/2026-01-02-bare
mkdir -p "$ok_wf" "$bare" "$gh/code/repo/.git" "$gh/code/notrepo" "$gh/Downloads" "$gh/shared/q/work/2026-01-01-g"
echo '---' > "$ok_wf/README.md"
echo '---' > "$gh/shared/q/work/2026-01-01-g/README.md"
cat > "$tmp/gw.conf" <<'X'
ROOTS=("$HOME/projects")
GROUP_ROOTS=("$HOME/shared")
WRITE_ALLOWED=("@repo:$HOME/code")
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
expect "gw: a root's README" allow "$(w "$gh/projects/README.md")"
expect "gw: a project's README" allow "$(w "$gh/projects/p/README.md")"
expect "gw: a dated data folder" allow "$(w "$gh/projects/p/data/2026-01-01-x/a.nii")"
expect "gw: an undated data folder asks" ask "$(w "$gh/projects/p/data/x/a.nii")"
expect "gw: a project's env" allow "$(w "$gh/projects/p/env/python/x")"
expect "gw: a group root's work folder" allow "$(w "$gh/shared/q/work/2026-01-01-g/a.csv")"
expect "gw: a group root's work folder needs a README" deny "$(w "$gh/shared/q/work/2026-01-02-h/a.csv")"
expect "gw: relative redirect in the start folder asks" ask "$(b 'echo hi > out.txt' "$gh/code")"
expect "gw: cd into the work folder first" allow "$(b "cd $ok_wf && python x.py > log.txt 2>&1" "$gh/code")"
expect "gw: cd ~ then write" ask "$(b 'cd && touch x' "$ok_wf")"
expect "gw: mkdir in home asks" ask "$(b 'mkdir -p ~/stray/sub')"
expect "gw: cp into Downloads asks" ask "$(b 'cp -r a.csv b.csv ~/Downloads/')"
expect "gw: rsync destination" ask "$(b 'rsync -av --delete src/ ~/Downloads/x/')"
expect "gw: through a wrapper" ask "$(b 'timeout 60 nice -n 5 touch ~/x')"
{ cat "$tmp/gw.conf"; echo 'GUARD_WRITES_MODE=log'; } > "$tmp/gwlog.conf"
expect "gw log mode: outside the layout goes through" allow "$(GWCONF=$tmp/gwlog.conf w "$gh/Downloads/clean.xlsx")"
grep -q "	log	$gh/Downloads/clean.xlsx" "$GUARD_WRITES_LOG" && ok "gw log mode: recorded" || bad "gw log mode: recorded"
expect "gw log mode: Claude's settings still ask" ask "$(GWCONF=$tmp/gwlog.conf gwrun Edit file_path "$gh/.claude/settings.json")"
expect "gw log mode: /tmp still refused" deny "$(GWCONF=$tmp/gwlog.conf w "$tmp/faketmp/out.txt")"
expect "gw log mode: remote home top goes through" allow "$(GWCONF=$tmp/gwlog.conf b 'scp out.csv cluster:')"
grep -q "	log	cluster:	remote-home" "$GUARD_WRITES_LOG" && ok "gw log mode: remote home recorded" || bad "gw log mode: remote home recorded"
expect "gw: tee to /tmp refused" deny "$(b "ls | tee -a $tmp/faketmp/x.log")"
expect "gw: curl -o to /tmp refused" deny "$(b "curl -sSLo $tmp/faketmp/f https://x.org/f")"
expect "gw: wget -O to /tmp refused" deny "$(b "wget -qO $tmp/faketmp/a.tgz https://x.org/a.tgz")"
expect "gw: wget -O- writes nothing" allow "$(b 'wget -qO- https://x.org/a.tgz | tar -xz')"
expect "gw: variable target skipped" allow "$(b 'echo x > "$OUT/a"')"
expect "gw: fd number is not a target" allow "$(b 'mkdir logs 2>/dev/null; echo x >&2')"
expect "gw: rsync -t is not a target dir" allow "$(b 'rsync -avt a/ b/')"
expect "gw: scp to remote home top asks" ask "$(b 'scp out.csv cluster:')"
expect "gw: scp to a remote path" allow "$(b 'scp out.csv cluster:/scratch/x/y/')"
expect "gw: scp into a remote home folder" allow "$(b 'scp tool.sh cluster:bin/')"
expect "gw: scp to a bare remote name asks" ask "$(b 'scp tool.sh cluster:tool.sh')"
expect "gw: a colon in a local name is local" allow "$(b 'cp a run-12:30.csv')"
expect "gw: rsync to an existing local name with a colon" allow "$(touch "$ok_wf/run-1:2"; b 'rsync -a a run-1:2')"
mkdir -p "$gh/code/repo/layout" "$gh/.config/work-layout"
cp "$tmp/gw.conf" "$gh/code/repo/layout/host.conf"
ln -s "$gh/code/repo/layout/host.conf" "$gh/.config/work-layout/host.conf"
expect "gw: the layout config by its real path asks" ask "$(GWCONF=$gh/.config/work-layout/host.conf w "$gh/code/repo/layout/host.conf")"
expect "gw log mode: the hook itself is code like any other" allow "$(GWCONF=$tmp/gwlog.conf w "$gw")"
expect "gw log mode: so is the layout check" allow "$(GWCONF=$tmp/gwlog.conf w "$repo/layout/check-layout.sh")"
expect "gw: heredoc body is not parsed" ask "$(b "cat <<'EOF' > ~/x.md
don't > /tmp/nothing
EOF")"
nw=$gh/projects/p/work/2026-01-03-new
expect "gw: README written first in the same command" allow "$(b "mkdir -p $nw/inputs && cat > $nw/README.md <<'X'
---
X
cp ~/Downloads/a.docx $nw/inputs/")"
expect "gw: no README in the command is refused" deny "$(b "mkdir -p $nw/x && cp a $nw/x/"  "$ok_wf")"
expect "gw: cp -r making a dated folder with no README is refused" deny "$(b "cp -r stuff $nw" "$ok_wf")"
expect "gw: mv making a dated folder with no README is refused" deny "$(b "mv olddir $nw/" "$ok_wf")"
expect "gw: rsync making a dated folder with no README is refused" deny "$(b "rsync -a src/ $nw/" "$ok_wf")"
expect "gw: moving a work folder that has its README" allow "$(b "mv $ok_wf $nw")"
expect "gw: cp -r with the README written first" allow "$(b "mkdir -p $nw && echo --- > $nw/README.md && cp -r stuff/. $nw/" "$ok_wf")"
expect "gw: cp into a work folder that has its README" allow "$(b "cp -r stuff $ok_wf/" "$gh/code")"
# Into an existing work/: judged at work/<name of each source>.
mkdir -p "$gh/src/2026-01-04-x" "$gh/src/2026-01-05-r" && echo --- > "$gh/src/2026-01-05-r/README.md"
for m in "cp -r src/2026-01-04-x $gh/projects/p/work/" "mv src/2026-01-04-x -t $gh/projects/p/work" "rsync -a src/2026-01-04-x $gh/projects/p/work/"; do
    expect "gw: $m with no README is refused" deny "$(b "$m" "$gh")"
done
expect "gw: cp -r into work/ of a folder with its README" allow "$(b "cp -r src/2026-01-05-r $gh/projects/p/work/" "$gh")"
expect "gw: mv -t into work/ of a folder with its README" allow "$(b "mv src/2026-01-05-r -t $gh/projects/p/work" "$gh")"
expect "gw: rsync of a folder's contents into work/ asks" ask "$(b "rsync -a src/2026-01-05-r/ $gh/projects/p/work/" "$gh")"
expect "gw: install -d of a folder with no README is refused" deny "$(b "install -d -m 755 $gh/projects/p/work/2026-01-06-i/logs")"
expect "gw: install -d in home asks" ask "$(b "install -dm700 ~/stray")"
expect "gw: install -m value is not a target" allow "$(b "install -m 644 a $ok_wf/a")"
expect "gw: cd - makes the folder unknown" allow "$(b 'cd - && touch x' "$gh/code")"
expect "gw: >& file is a target" deny "$(b "make >& $tmp/faketmp/build.log")"
expect "gw: >&2 is not a target" allow "$(b 'echo x >&2; echo y >&-')"
expect "gw: comment is ignored" allow "$(b "# echo > $tmp/faketmp/x
ls")"
expect "gw: an apostrophe in a comment, then a stray write asks" ask "$(b "# the person's notes
echo hi > ~/loose.txt")"
expect "gw: an apostrophe in a comment, then /tmp refused" deny "$(b "# the person's notes
echo hi > $tmp/faketmp/x.txt")"
expect "gw: a heredoc inside quotes, then a stray write asks" ask "$(b "ssh host 'python3 - <<EOF
print(1)
EOF'
echo hi > ~/loose.txt")"
expect "gw: mkdir -m value is not a target" allow "$(b "mkdir -m 700 $ok_wf/x")"
expect "gw: touch -d value is not a target" allow "$(b "touch -d '2 days ago' $ok_wf/f")"
expect "gw: cp -t names the target" ask "$(b "cp -t ~/Downloads a b")"
expect "gw: parse failure allows" allow "$(b 'echo "unterminated > ~/x')"
grep -q "parse-error" "$GUARD_WRITES_LOG" && ok "gw: parse failure logged" || bad "gw: parse failure logged"
grep -q "	ask	$gh/Downloads/clean.xlsx" "$GUARD_WRITES_LOG" && ok "gw: decisions logged" || bad "gw: decisions logged"
expect "gw: no config allows" allow "$(GWCONF=$tmp/none.conf w "$gh/Downloads/x")"
{ cat "$tmp/gw.conf"; echo 'GUARD_WRITES_MODE=deny'; } > "$tmp/gwdeny.conf"
expect "gw: deny mode refuses" deny "$(GWCONF=$tmp/gwdeny.conf w "$gh/Downloads/x")"
expect "gw: deny mode still allows the layout" allow "$(GWCONF=$tmp/gwdeny.conf w "$ok_wf/x")"
expect "gw: other tools ignored" allow "$(gwrun Read file_path /tmp/x)"

# claude-whoami: names the account from CLAUDE_ACCOUNTS, reads the email, and puts the title in, or says it wasn't recorded.
cw=$tmp/cw; mkdir -p "$cw/acct" "$cw/acct2" "$cw/conf"
printf '{"oauthAccount":{"emailAddress":"me@example.org"}}' > "$cw/acct/.claude.json"
printf '{"oauthAccount":{"emailAddress":"default@example.org"}}' > "$cw/.claude.json"
printf 'CLAUDE_ACCOUNTS="%s=work %s=second"\n' "$cw/acct" "$cw/acct2" > "$cw/conf/default.conf"
cwr() { env -u CHECK_LAYOUT_CONF -u CLAUDE_SESSION_TITLE CLAUDE_CONFIG_DIR=$cw/acct CLAUDE_CODE_SESSION_ID=abcdef1234 CHECK_LAYOUT_CONF_DIR=$cw/conf HOME=$cw "$@"; }
today=$(date +%F)
expect "claude-whoami: no title says so, with the session id" "claude: work account (me@example.org) · title not recorded (session abcdef12) · $today" "$(cwr "$repo/guards/claude-whoami")"
expect "claude-whoami: no title and no session id" "claude: work account (me@example.org) · title not recorded · $today" "$(cwr env -u CLAUDE_CODE_SESSION_ID "$repo/guards/claude-whoami")"
expect "claude-whoami: --title" "claude: work account (me@example.org) · \"Fix the parser\" · $today" "$(cwr "$repo/guards/claude-whoami" --title "Fix the parser")"
expect "claude-whoami: CLAUDE_SESSION_TITLE" "claude: work account (me@example.org) · \"From env\" · $today" "$(cwr env CLAUDE_SESSION_TITLE="From env" "$repo/guards/claude-whoami")"
expect "claude-whoami: --json keeps every field" "config_dir session_id title date email organization account" \
    "$(cwr "$repo/guards/claude-whoami" --title t --json | python3 -c 'import json,sys; print(*json.load(sys.stdin))')"
expect "claude-whoami: another config folder doesn't borrow ~/.claude.json" "claude: second account · title not recorded (session abcdef12) · $today" \
    "$(cwr env CLAUDE_CONFIG_DIR="$cw/acct2" "$repo/guards/claude-whoami")"
expect "claude-whoami: the default ~/.claude uses ~/.claude.json" "claude: claude account (default@example.org) · title not recorded (session abcdef12) · $today" \
    "$(cwr env -u CLAUDE_CONFIG_DIR "$repo/guards/claude-whoami")"

# branch-start, seed-target and branch-status: a branch's goal and status live in empty commits;
# a worktree gets target/ folders seeded from the main checkout's.
bs=$tmp/bs; mkdir -p "$bs/code" "$bs/bin"
git init -q --bare -b main "$bs/origin.git"
git init -q -b main "$bs/code/r" && git -C "$bs/code/r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
git -C "$bs/code/r" remote add origin "$bs/origin.git" && git -C "$bs/code/r" push -q origin main && git -C "$bs/code/r" remote set-head origin main
printf '#!/bin/sh\necho "gh $*" >> "%s/gh.log"\n' "$bs" > "$bs/bin/gh" && chmod +x "$bs/bin/gh"
printf '#!/bin/sh\ncase $1 in metadata) echo %s ;; *) echo "cargo $* in $PWD" >> "%s/cargo.log" ;; esac\n' \
    "'{\"packages\":[{\"name\":\"foo\"},{\"name\":\"bar\"}]}'" "$bs" > "$bs/bin/cargo" && chmod +x "$bs/bin/cargo"
mkdir -p "$bs/code/r/target/debug/deps" "$bs/code/r/target/debug/incremental/foo-1" "$bs/code/r/untracked/target/debug"
touch "$bs/code/r/target/debug/deps/libfoo.rlib" "$bs/code/r/target/debug/incremental/foo-1/x" "$bs/code/r/target/debug/.cargo-lock"
printf 'CODE_ROOTS=("%s/elsewhere" "%s/code")\nCLAUDE_ACCOUNTS="%s=work"\n' "$bs" "$bs" "$cw/acct" > "$bs/layout.conf"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
cwr env CLAUDE_SESSION_TITLE="from env" WORKTREES_DIR="" CHECK_LAYOUT_CONF=$bs/layout.conf "$repo/branches/branch-start" --scope "parser only" r feat/a "fix the parser" >/dev/null
expect "branch-start goal commit" "Goal: fix the parser|Scope: parser only|Started by: work account (me@example.org) · \"from env\" · $today" \
    "$(git -C "$bs/code/r" log -1 --format=%B feat/a | sed '/^$/d' | paste -sd'|')"
git -C "$bs/code/r" rev-parse -q --verify 'feat/a@{upstream}' >/dev/null 2>&1 && bad "branch-start: a new branch tracks nothing" || ok "branch-start: a new branch tracks nothing"
expect "branch-start: from origin's default branch" "$(git -C "$bs/code/r" rev-parse origin/main)" "$(git -C "$bs/code/r" rev-parse feat/a~1)"
cwr env WORKTREES_DIR="$bs/code/.worktrees" PATH="$bs/bin:$PATH" "$repo/branches/branch-start" --title "my chat" --pr "$bs/code/r" feat/b "add a test" >/dev/null
[ -d "$bs/code/.worktrees/r--feat-b" ] && ok "branch-start makes a worktree" || bad "branch-start makes a worktree"
expect "branch-start: Started by is the claude-whoami line" "Started by: work account (me@example.org) · \"my chat\" · $today" \
    "$(git -C "$bs/code/r" log -1 --format=%B feat/b | grep '^Started by:')"
expect "branch-start --pr pushes and tracks the branch" "origin/feat/b" "$(git -C "$bs/code/r" rev-parse --abbrev-ref 'feat/b@{upstream}' 2>/dev/null)"
grep -q "^gh pr create --draft --title add a test" "$bs/gh.log" 2>/dev/null && ok "branch-start --pr opens a draft PR" || bad "branch-start --pr opens a draft PR"
wtb=$bs/code/.worktrees/r--feat-b
expect "branch-start seeds target/ with hard links" "$(stat -c %i "$bs/code/r/target/debug/deps/libfoo.rlib")" "$(stat -c %i "$wtb/target/debug/deps/libfoo.rlib" 2>/dev/null)"
[ ! -e "$wtb/target/debug/incremental" ] && ok "seed-target drops the incremental caches" || bad "seed-target drops the incremental caches"
[ -f "$wtb/target/debug/.cargo-lock" ] && [ "$(stat -c %i "$wtb/target/debug/.cargo-lock")" != "$(stat -c %i "$bs/code/r/target/debug/.cargo-lock")" ] \
    && ok "seed-target gives the worktree its own cargo lock" || bad "seed-target gives the worktree its own cargo lock"
expect "seed-target cleans the workspace's own packages" "cargo clean -q -p foo -p bar in $wtb" "$(cat "$bs/cargo.log" 2>/dev/null)"
[ ! -e "$wtb/untracked" ] && ok "seed-target skips a folder the worktree doesn't have" || bad "seed-target skips a folder the worktree doesn't have"
git -C "$bs/code/.worktrees/r--feat-b" commit -q --allow-empty -m "Status: next: write the docs"
git -C "$bs/code/r" branch -q nogoal main && git -C "$bs/code/r" commit -q --allow-empty -m "work on nogoal" 2>/dev/null
git -C "$bs/code/r" switch -q nogoal && git -C "$bs/code/r" commit -q --allow-empty -m "a change" && git -C "$bs/code/r" switch -q main
git -C "$bs/code/r" branch -q merged main
st=$(CHECK_LAYOUT_CONF=$bs/layout.conf "$repo/branches/branch-status")
grep -q "^r	feat/a	[0-9-]*	fix the parser	-$" <<<"$st" && ok "branch-status: goal, no status" || bad "branch-status: goal, no status ($st)"
grep -q "^r	feat/b	.*	add a test	next: write the docs$" <<<"$st" && ok "branch-status: latest status" || bad "branch-status: latest status"
grep -q "^r	nogoal	.*(no goal commit)" <<<"$st" && ok "branch-status: no goal commit" || bad "branch-status: no goal commit"
grep -q "	merged	" <<<"$st" && bad "branch-status skips merged branches" || ok "branch-status skips merged branches"
expect "branch-status: folders given override CODE_ROOTS" "" "$(CHECK_LAYOUT_CONF=$bs/layout.conf "$repo/branches/branch-status" "$bs/elsewhere")"
CHECK_LAYOUT_CONF=$tmp/missing.conf "$repo/branches/branch-status" >/dev/null 2>&1 && bad "branch-status needs a code folder" || ok "branch-status needs a code folder"
CHECK_LAYOUT_CONF=$bs/layout.conf "$repo/branches/branch-start" r feat/a "again" >/dev/null 2>&1 && bad "branch-start refuses an existing branch" || ok "branch-start refuses an existing branch"
git -C "$bs/code/r" worktree add -q "$bs/code/.worktrees/r--merged" merged
PATH="$bs/bin:$PATH" "$repo/branches/seed-target" "$bs/code/.worktrees/r--merged" >/dev/null
[ -f "$bs/code/.worktrees/r--merged/target/debug/deps/libfoo.rlib" ] && ok "seed-target after a plain git worktree add" || bad "seed-target after a plain git worktree add"
grep -q "exists, left as it is" <<<"$(PATH="$bs/bin:$PATH" "$repo/branches/seed-target" "$bs/code/.worktrees/r--merged")" \
    && ok "seed-target leaves an existing target/" || bad "seed-target leaves an existing target/"
"$repo/branches/seed-target" "$bs/code/r" >/dev/null 2>&1 && bad "seed-target refuses the main checkout" || ok "seed-target refuses the main checkout"
CHECK_LAYOUT_CONF=$tmp/missing.conf "$repo/branches/branch-start" r feat/c "no code folder" >/dev/null 2>&1 && bad "branch-start finds repos only in the code folders" || ok "branch-start finds repos only in the code folders"
sed '3a # an extra header line' "$repo/branches/branch-start" > "$bs/branch-start" && chmod +x "$bs/branch-start"
bsh=$("$bs/branch-start" -h)
grep -q "^# an extra header line$" <<<"$bsh" && [ "$(tail -1 <<<"$bsh")" = "$(grep -m1 -B1 '^set -euo' "$bs/branch-start" | head -1)" ] \
    && ok "branch-start -h prints the whole header" || bad "branch-start -h prints the whole header"
grep -q "^# Keep the main checkout's target/ built" "$repo/branches/seed-target" && ok "seed-target says to keep the main target/ built" || bad "seed-target says to keep the main target/ built"

# guard-commands: reading the secrets file is refused; naming it in text is not.
gc=$repo/settings/guard-commands
gcr() { python3 -c 'import json,sys;print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$1" | HOME=/home/u "$gc" 2>/dev/null; echo $?; }
sf='.secrets''.env'
expect "guard-commands refuses cat of secrets" 2 "$(gcr "cat ~/$sf")"
expect "guard-commands refuses grep of secrets" 2 "$(gcr "grep KEY /home/u/$sf | head")"
expect "guard-commands refuses redirect from secrets" 2 "$(gcr "python3 x.py < ~/$sf")"
expect "guard-commands refuses cat after cd ~" 2 "$(gcr "cd ~ && cat $sf")"
expect "guard-commands refuses a substitution in an echo" 2 "$(gcr "echo \"\$(cat ~/$sf)\"")"
expect "guard-commands allows sourcing secrets" 0 "$(gcr "source ~/$sf && run")"
expect "guard-commands allows ls -l of secrets" 0 "$(gcr "ls -l ~/$sf")"
expect "guard-commands allows naming secrets in text" 0 "$(gcr "echo 'deny rule for ~/$sf added' >> log.md")"
expect "guard-commands allows a commit message" 0 "$(gcr "git commit -am \"Refuse cat ~/$sf\" && git push")"
expect "guard-commands allows a heredoc body" 0 "$(gcr "cat > notes.md <<'EOF'
Never cat ~/$sf or grep it.
EOF")"
expect "guard-commands still reads after a heredoc" 2 "$(gcr "cat > notes.md <<'EOF'
x
EOF
cat ~/$sf")"
expect "guard-commands lets deletes follow the person's approval" 0 "$(gcr 'rm ~/onedrive/old/a.pdf')"
expect "guard-commands allows a docs grep naming secrets" 0 "$(gcr "grep -rn \"~/$sf\" ~/code/how-i-ai")"
expect "guard-commands allows secrets in a comment" 0 "$(gcr "python3 -c \"print(1)\" # see ~/$sf")"
expect "guard-commands allows wc -l of secrets" 0 "$(gcr "wc -l ~/$sf")"
expect "guard-commands allows appending to secrets" 0 "$(gcr "cat >> ~/$sf <<'EOF'
X=1
EOF")"
expect "guard-commands refuses /bin/cat of secrets" 2 "$(gcr "/bin/cat ~/$sf")"
expect "guard-commands refuses a quoted full path" 2 "$(gcr "cat \"\$HOME/$sf\"")"

# vm-cleanup: the guard-writes log keeps its last 30 days.
printf '2020-01-01T00:00:00\tWrite\task\t/x\tk\n%s\tWrite\tallow\t/y\tk\n' "$(date +%FT%T)" > "$tmp/trim.log"
GUARD_WRITES_LOG=$tmp/trim.log PYTHONDONTWRITEBYTECODE=1 CHECK_LAYOUT_CONF=/dev/null python3 -c 'import sys; from importlib.machinery import SourceFileLoader as L
L("vc", sys.argv[1]).load_module().trim_guard_log()' "$repo/guards/vm-cleanup"
expect "vm-cleanup trims the guard-writes log" "allow" "$(cut -f3 "$tmp/trim.log" | paste -sd' ')"

# vm-cleanup: a worktree goes only when its work is already in main; the dry run changes nothing.
vc=$tmp/vc; mkdir -p "$vc/home" "$vc/wt" "$vc/bin"
printf '#!/bin/sh\necho "[]"\n' > "$vc/bin/gh" && chmod +x "$vc/bin/gh"
git init -q --bare -b main "$vc/origin.git" && git clone -q "$vc/origin.git" "$vc/repo" 2>/dev/null
echo a > "$vc/repo/a.txt" && git -C "$vc/repo" add a.txt && git -C "$vc/repo" commit -q -m init
git -C "$vc/repo" push -q origin main && git -C "$vc/repo" remote set-head origin main
for x in in-main commits dirty recent ignored; do git -C "$vc/repo" worktree add -q --no-track -b "$x" "$vc/wt/$x" origin/main; done
echo b > "$vc/wt/commits/b.txt" && git -C "$vc/wt/commits" add b.txt && git -C "$vc/wt/commits" commit -q -m "local work"
echo c > "$vc/wt/dirty/c.txt"
printf 'results/\ntarget/\n' >> "$vc/repo/.git/info/exclude"
mkdir -p "$vc/wt/in-main/target" "$vc/wt/ignored/results" && touch "$vc/wt/in-main/target/x" "$vc/wt/ignored/results/out.csv"
find "$vc/wt" -exec touch -h -d '3 days ago' {} +
touch "$vc/wt/recent/a.txt"
vcr() { HOME=$vc/home WORKTREES_DIR=$vc/wt PATH="$vc/bin:$PATH" CHECK_LAYOUT_CONF=/dev/null PYTHONDONTWRITEBYTECODE=1 \
    XDG_STATE_HOME=$vc/state GUARD_WRITES_LOG=$vc/gw.log "$@"; }
vplan=$(vcr python3 -c 'import sys; from importlib.machinery import SourceFileLoader as L
m = L("vc", sys.argv[1]).load_module(); print(*[d for d, _, _ in m.plan("routine")], sep="\n")' "$repo/guards/vm-cleanup")
grep -q "^remove worktree in-main (already in origin/main; branch kept)$" <<<"$vplan" && ok "vm-cleanup removes a clean worktree already in main" || bad "vm-cleanup removes a clean worktree already in main ($vplan)"
for x in commits dirty recent ignored; do
    grep -q "remove worktree $x " <<<"$vplan" && bad "vm-cleanup keeps a worktree with $x" || ok "vm-cleanup keeps a worktree with $x"
done
printf '2020-01-01T00:00:00\tWrite\task\t/x\tk\n' > "$vc/gw.log"
vdry=$(vcr "$repo/guards/vm-cleanup" --level routine)
grep -q "^would: remove worktree in-main " <<<"$vdry" && ok "vm-cleanup dry run lists what it would do" || bad "vm-cleanup dry run lists what it would do"
[ -d "$vc/wt/in-main" ] && [ ! -e "$vc/state" ] && [ "$(wc -l < "$vc/gw.log")" = 1 ] \
    && ok "vm-cleanup dry run changes nothing" || bad "vm-cleanup dry run changes nothing"

# reap-orphans: which processes are orphans and which to kill, decided on fake process records.
ro=$(PYTHONDONTWRITEBYTECODE=1 env -u REAP_ORPHANS_UNITS python3 - "$repo/guards/reap-orphans" <<'X'
import re, sys
from importlib.machinery import SourceFileLoader as L
m = L("ro", sys.argv[1]).load_module()
def p(pid, ppid, cg, cmd, age_h, cpu=5):
    return {"pid": pid, "ppid": ppid, "cpu": cpu, "start": int((200000 - age_h * 3600) * 100), "cmd": cmd,
            "cgroup": "/user.slice/user-1000.slice/" + cg, "rss_kb": 2048, "uid": 1000}
remote = "user@1000.service/app.slice/claude-remote-a.service"
procs = {x["pid"]: x for x in [
    p(50, 1, "user@1000.service/init.scope", "/usr/lib/systemd/systemd --user", 99),
    p(100, 1, "session-3.scope", "node server.js", 48), p(101, 100, "session-3.scope", "node worker", 48),
    p(200, 1, "session-3.scope", "node young.js", 2),
    p(300, 1, "user@1000.service/app.slice/preview.service", "python3 -m http.server", 48),
    p(400, 1, remote, "tmux new -d", 48),
    p(500, 1, "session-3.scope", "busy.sh", 48, cpu=9),
    p(600, 50, remote, "vite", 48),
    p(700, 42, "session-3.scope", "child of a live shell", 48),
    p(800, 1, "session-3.scope", "my-keeper --serve", 48)]}
old = {f"{q}:{procs[q]['start']}": {"cpu": 5, "idle": 1} for q in (100, 200, 500, 600)}
keep = re.compile("|".join(f"(?:{k})" for k in m.ALWAYS_KEEP + ["^my-keeper"]))
for min_age, idle_runs in ((24, 2), (1, 1)):
    rows, new = m.orphans(procs, old, 200000, keep, min_age, idle_runs, tick=100)
    print(" ".join(f"{r['pid']}{'K' if r['kill'] else ''}" for r in sorted(rows, key=lambda r: r["pid"])), end="|")
print(rows[0]["tree"], rows[0]["rss_mb"], sorted(v["idle"] for v in new.values()))
X
)
expect "reap-orphans decides on orphans, cgroups, the keep list, age and idle runs" \
    "100K 200 500 600K|100K 200K 500 600K|[100, 101] 4 [0, 2, 2, 2]" "$ro"
mkdir -p "$tmp/ro"
HOME=$tmp/ro XDG_STATE_HOME=$tmp/ro/state "$repo/guards/reap-orphans" >/dev/null
[ ! -e "$tmp/ro/state" ] && ok "reap-orphans report saves no state" || bad "reap-orphans report saves no state"

# vm-health: counts the words loaded at session start, following @ imports once each, with each
# CLAUDE.md from the start folder up, the memory index of the start folder's git repo and the
# skills' descriptions.
vh=$tmp/vh; mkdir -p "$vh/home/.claude" "$vh/start/sub" && git init -q "$vh/start"
mem=$vh/home/.claude/projects/$(sed 's/[^A-Za-z0-9]/-/g' <<<"$vh/start")/memory; mkdir -p "$mem"
echo 'one two @extra.md' > "$vh/home/.claude/CLAUDE.md"
echo 'three @CLAUDE.md `@not.md`' > "$vh/home/.claude/extra.md"
echo 'not counted at all' > "$vh/home/.claude/not.md"
echo 'four' > "$vh/CLAUDE.md"
echo 'five' > "$vh/start/CLAUDE.md"
echo 'six seven' > "$mem/MEMORY.md"
# Skill descriptions load too, a linked skill's included: eight nine, then ten eleven twelve.
mkdir -p "$vh/home/.claude/skills/a" "$vh/linked"
printf -- '---\nname: a skill\ndescription: eight nine\n---\nnot counted\n' > "$vh/home/.claude/skills/a/SKILL.md"
printf -- '---\nname: b\ndescription: >\n  ten eleven\n  twelve\nlicense: x\n---\nnot counted\n' > "$vh/linked/SKILL.md"
ln -s "$vh/linked" "$vh/home/.claude/skills/b"
vho=$(cd "$vh/start/sub" && env -u CLAUDE_CONFIG_DIR HOME=$vh/home DISK_WARN=101 DISK_STOP=101 MEM_WARN=0 MEM_STOP=0 WORD_BUDGET=5 \
    CHECK_LAYOUT_CONF=/dev/null "$repo/guards/vm-health" --hook)
grep -q "^Session start: 15 words loaded (budget 5)\.$" <<<"$vho" && ok "vm-health counts the session-start words" || bad "vm-health counts the session-start words ($vho)"
grep -q "^- What loads at session start is 15 words, over the budget of 5" <<<"$vho" && ok "vm-health warns over the word budget" || bad "vm-health warns over the word budget"

# vm-health: over a limit it says a clean-up started only when systemctl started it; else how to run it.
mkdir -p "$vh/bin"
vhs() { # systemctl-exit-code: vm-health --hook with every limit crossed
    printf '#!/bin/sh\nexit %s\n' "$1" > "$vh/bin/systemctl" && chmod +x "$vh/bin/systemctl"
    env -u CLAUDE_CONFIG_DIR HOME=$vh/home PATH="$vh/bin:$PATH" DISK_WARN=1 DISK_STOP=101 MEM_WARN=101 MEM_STOP=0 \
        CHECK_LAYOUT_CONF=/dev/null "$repo/guards/vm-health" --hook
}
vhn=$(vhs 5)
grep -q "has been started\|are being reaped" <<<"$vhn" && bad "vm-health claims no clean-up it didn't start" || ok "vm-health claims no clean-up it didn't start"
grep -q "No vm-cleanup unit is installed: run .*vm-cleanup --auto" <<<"$vhn" && grep -q "No reap-orphans unit is installed: run .*reap-orphans --kill" <<<"$vhn" \
    && ok "vm-health says how to run the clean-ups by hand" || bad "vm-health says how to run the clean-ups by hand ($vhn)"
vhy=$(vhs 0)
grep -q "has been started" <<<"$vhy" && grep -q "are being reaped" <<<"$vhy" && ok "vm-health says the clean-ups started" || bad "vm-health says the clean-ups started"
# A layout check that hangs is cut off before the hook's own 20 s, and the rest still reports.
echo 'sleep 11' > "$tmp/slow.conf"
vht=$(cd "$vh/start" && timeout 20 env HOME=$vh/home DISK_WARN=101 MEM_WARN=0 WORKTREES_DIR=/nonexistent CHECK_LAYOUT_CONF=$tmp/slow.conf "$repo/guards/vm-health" --hook)
grep -q "^Layout check: did not finish (exit 124)" <<<"$vht" && grep -q "^Session start: " <<<"$vht" \
    && ok "vm-health cuts off a slow layout check" || bad "vm-health cuts off a slow layout check ($vht)"

# guards/limits: the one home of the limits; the environment overrides them.
lim() { sed -n "s/^$1=//p" "$repo/guards/limits"; }
expect "vm-cleanup reads guards/limits" "$(lim DISK_WARN) $(lim DISK_STOP)" "$(env -u DISK_WARN -u DISK_STOP CHECK_LAYOUT_CONF=/dev/null PYTHONDONTWRITEBYTECODE=1 python3 -c '
import sys; from importlib.machinery import SourceFileLoader as L
m = L("vc", sys.argv[1]).load_module(); print(f"{m.DISK_WARN:g} {m.DISK_STOP:g}")' "$repo/guards/vm-cleanup")"
expect "reap-orphans reads guards/limits" "$(lim MEM_WARN)" "$(env -u MEM_WARN PYTHONDONTWRITEBYTECODE=1 python3 -c '
import sys; from importlib.machinery import SourceFileLoader as L
print(format(L("ro", sys.argv[1]).load_module().MEM_WARN, "g"))' "$repo/guards/reap-orphans")"
expect "the environment overrides guards/limits" 7 "$(MEM_WARN=7 PYTHONDONTWRITEBYTECODE=1 python3 -c '
import sys; from importlib.machinery import SourceFileLoader as L
print(format(L("ro", sys.argv[1]).load_module().MEM_WARN, "g"))' "$repo/guards/reap-orphans")"
grep -q '[0-9]%' "$repo/guards/systemd/vm-cleanup.timer" && bad "the cleanup timer names no limit" || ok "the cleanup timer names no limit"

# buildq: runs a command in a free slot; status shows it; refuses at DISK_STOP (from guards/limits or the environment).
bq=$repo/guards/buildq
bqo=$(XDG_RUNTIME_DIR=$tmp/bqrt BUILDQ_SLOTS=2 DISK_STOP=101 "$bq" bash -c '"$0" status' "$bq")
grep -q "^slot 0: busy  pid [0-9]* since .*: bash -c" <<<"$bqo" && grep -q "^slot 1: free$" <<<"$bqo" \
    && ok "buildq runs a command in a slot and status shows it" || bad "buildq runs a command in a slot and status shows it ($bqo)"
expect "buildq status after it ends" "slot 0: free|slot 1: free" "$(XDG_RUNTIME_DIR=$tmp/bqrt BUILDQ_SLOTS=2 "$bq" status | grep ^slot | paste -sd'|')"
expect "buildq passes the command's exit code" 3 "$(XDG_RUNTIME_DIR=$tmp/bqrt DISK_STOP=101 "$bq" sh -c 'exit 3'; echo $?)"
expect "buildq refuses at DISK_STOP" 3 "$(XDG_RUNTIME_DIR=$tmp/bqrt DISK_STOP=0 "$bq" true 2>/dev/null; echo $?)"
mkdir -p "$tmp/bqg" && cp "$bq" "$tmp/bqg/" && sed 's/^DISK_STOP=.*/DISK_STOP=0/' "$repo/guards/limits" > "$tmp/bqg/limits"
expect "buildq reads DISK_STOP from guards/limits" 3 "$(env -u DISK_STOP XDG_RUNTIME_DIR=$tmp/bqrt "$tmp/bqg/buildq" true 2>/dev/null; echo $?)"
# buildq --mem: a fake user slice with a 10 GB limit, 7 GB in use and 1 GB of it page cache, so 4 GB is free.
mkdir -p "$tmp/bqcg"; echo $((10 << 30)) > "$tmp/bqcg/memory.max"; echo $((7 << 30)) > "$tmp/bqcg/memory.current"
echo "file $((1 << 30))" > "$tmp/bqcg/memory.stat"
bqm() { XDG_RUNTIME_DIR=$tmp/bqrt BUILDQ_CGROUP=$tmp/bqcg DISK_STOP=101 "$bq" "$@"; }
expect "buildq status shows the memory left" "memory: limit 10.0 GB, in use outside buildq 6.0 GB, held by --mem jobs 0.0 GB, free 4.0 GB" "$(bqm status | tail -1)"
expect "buildq refuses a cap over the limit" 4 "$(bqm --mem 11G true 2>/dev/null; echo $?)"
expect "buildq waits while a cap doesn't fit" 124 "$(XDG_RUNTIME_DIR=$tmp/bqrt BUILDQ_CGROUP=$tmp/bqcg DISK_STOP=101 timeout 2 "$bq" --mem 5G true 2>/dev/null; echo $?)"
expect "buildq refuses a size it can't read" 2 "$(bqm --mem 5GB true 2>/dev/null; echo $?)"
expect "buildq refuses systemd-run with its own MemoryMax" 2 "$(bqm systemd-run --user --scope -p MemoryMax=4G true 2>/dev/null; echo $?)"

# how-i-ai-pull: hourly and catching up after downtime; fast-forwards the clone, and leaves local changes.
pu=$repo/guards/systemd/how-i-ai-pull
grep -qx 'OnUnitActiveSec=1h' "$pu.timer" && grep -qx 'Persistent=true' "$pu.timer" && ok "how-i-ai-pull runs hourly, persistent" || bad "how-i-ai-pull runs hourly, persistent"
ph=$tmp/pull; mkdir -p "$ph/code"
git init -q --bare -b main "$ph/origin.git" && git clone -q "$ph/origin.git" "$ph/up" 2>/dev/null
echo a > "$ph/up/f" && git -C "$ph/up" add f && git -C "$ph/up" commit -q -m one && git -C "$ph/up" push -q origin main
git clone -q "$ph/origin.git" "$ph/code/how-i-ai"
pull() { eval "$(sed -n 's/^ExecStart=//p' "$pu.service" | sed "s#%h#$ph#g")"; }
echo b > "$ph/up/f" && git -C "$ph/up" commit -q -am two && git -C "$ph/up" push -q origin main
pull && expect "how-i-ai-pull fast-forwards" b "$(cat "$ph/code/how-i-ai/f")" || bad "how-i-ai-pull fast-forwards"
echo c > "$ph/up/f" && git -C "$ph/up" commit -q -am three && git -C "$ph/up" push -q origin main
echo mine > "$ph/code/how-i-ai/f"
pull 2>/dev/null && bad "how-i-ai-pull fails on local changes" || expect "how-i-ai-pull fails on local changes and leaves them" mine "$(cat "$ph/code/how-i-ai/f")"

# secret-set: adds, replaces or deletes one variable, keeps the rest, mode 600, never prints the value.
ss=$tmp/secrets.env
printf '# keep me\nexport OTHER=x\nexport TOK=old\nTOK=dup\n' > "$ss"
out=$(echo 'n3w val' | SECRETS_FILE=$ss "$repo/guards/secret-set" TOK)
expect "secret-set: replaces in place and drops duplicates" "# keep me|export OTHER=x|export TOK='n3w val'" "$(paste -sd'|' "$ss")"
expect "secret-set: says replaced, never the value" "secret-set: TOK replaced in $ss" "$out"
expect "secret-set: mode 600" 600 "$(stat -c %a "$ss")"
echo abc | SECRETS_FILE=$ss "$repo/guards/secret-set" NEW --comment "for a test" >/dev/null
expect "secret-set: appends a new one after its comment" "# for a test|export NEW=abc" "$(tail -2 "$ss" | paste -sd'|')"
expect "secret-set: the file sources to the values" "n3w val abc" "$(bash -c ". '$ss'; echo \"\$TOK \$NEW\"")"
printf '' | SECRETS_FILE=$ss "$repo/guards/secret-set" NEW 2>/dev/null && bad "secret-set: refuses an empty value" || ok "secret-set: refuses an empty value"
echo x | SECRETS_FILE=$ss "$repo/guards/secret-set" 'BAD-NAME' 2>/dev/null && bad "secret-set: refuses a bad name" || ok "secret-set: refuses a bad name"
expect "secret-set: a refused call leaves the file" "abc" "$(bash -c ". '$ss'; echo \"\$NEW\"")"
printf 'export DROP=v1\nexport KEEP=k\nDROP=v2\n' >> "$ss"
out=$(SECRETS_FILE=$ss "$repo/guards/secret-set" --delete NEW)
expect "secret-set --delete: says removed, never the value" "secret-set: NEW removed from $ss" "$out"
expect "secret-set --delete: removes the line, keeps comments and the rest" "# keep me|export OTHER=x|export TOK='n3w val'|# for a test|export DROP=v1|export KEEP=k|DROP=v2" "$(paste -sd'|' "$ss")"
SECRETS_FILE=$ss "$repo/guards/secret-set" --delete DROP >/dev/null
expect "secret-set --delete: removes every line for the name" "# keep me|export OTHER=x|export TOK='n3w val'|# for a test|export KEEP=k" "$(paste -sd'|' "$ss")"
expect "secret-set --delete: mode 600" 600 "$(stat -c %a "$ss")"
expect "secret-set --delete: says when the name is not set" "secret-set: DROP not set in $ss" "$(SECRETS_FILE=$ss "$repo/guards/secret-set" --delete DROP)"
SECRETS_FILE=$ss "$repo/guards/secret-set" --delete 'BAD-NAME' 2>/dev/null && bad "secret-set --delete: refuses a bad name" || ok "secret-set --delete: refuses a bad name"

[ $fail = 0 ] && echo "all tests passed" || { echo "some tests failed"; exit 1; }
