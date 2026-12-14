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

[ $fail = 0 ] && echo "all tests passed" || { echo "some tests failed"; exit 1; }
