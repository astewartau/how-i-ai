#!/bin/bash
# check-layout.sh: report folders that break the projects/<p>/{data,work,env}
# layout (how-i-ai repo, docs/03-folder-layout.md). Read-only: it never changes,
# moves or deletes anything. Portable: what each machine allows comes from a
# config file, <machine>.conf next to this script (or $CHECK_LAYOUT_CONF).
#
#   check-layout.sh            # roots from the config
#   check-layout.sh <root>...  # just these roots
#
# Each finding is one line, KIND<TAB>path<TAB>detail, then a count per kind.
# Exit 0 unless the script itself fails.
#
# Config variables (bash):
#   ROOTS            roots to check, e.g. ("$HOME/work")
#   TOP_ALLOWED      what may sit at the top of a root
#   TOP_LEGACY       allowed for now, reported as legacy-top (being emptied)
#   PROJECT_ALLOWED  what may sit in projects/<p>/
#   REQUIRE_SLURM    1 on Bunya: refuse to run outside a job
set -u

here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
conf=${CHECK_LAYOUT_CONF:-$here/$(hostname -s).conf}
[ -f "$conf" ] || { echo "check-layout.sh: no config $conf" >&2; exit 2; }
ROOTS=(); TOP_ALLOWED=""; TOP_LEGACY=""; REQUIRE_SLURM=0
PROJECT_ALLOWED="data work env README.md"
# shellcheck source=/dev/null
. "$conf"

if [ "$REQUIRE_SLURM" = 1 ] && [ -z "${SLURM_JOB_ID:-}" ] && [ "${CHECK_LAYOUT_ALLOW_LOCAL:-0}" != 1 ]; then
    echo "check-layout.sh: run this inside a Slurm job, not on the login node" >&2
    exit 2
fi
[ $# -gt 0 ] && ROOTS=("$@")
[ ${#ROOTS[@]} -gt 0 ] || { echo "check-layout.sh: no roots" >&2; exit 2; }

DATA_FIELDS="What Source Date By Manifest Privacy Changed Backup"
WORK_FIELDS="Goal Inputs Code Status Updated Outputs Kind Keep Delete"

declare -A count=()
report() { # kind path detail
    printf '%s\t%s\t%s\n' "$1" "$2" "$3"
    count[$1]=$(( ${count[$1]:-0} + 1 ))
}
in_list() { local w=$1; shift; for x in $1; do [ "$x" = "$w" ] && return 0; done; return 1; }
field() { sed -n "s/^$2:[[:space:]]*//p" "$1" | head -n 1 | sed 's/[[:space:]]*$//'; }
is_private() { case "${1,,}" in patient*|ukb*|private*) return 0 ;; *) return 1 ;; esac; }

check_fields() { # readme fields
    local f v
    for f in $2; do
        v=$(field "$1" "$f")
        if [ -z "$v" ]; then report missing-field "$1" "$f"
        elif [ "${v#<}" != "$v" ]; then report unfilled-field "$1" "$f"; fi
    done
}
check_private_perms() { # dir privacy
    is_private "$2" || return 0
    local hit
    hit=$(find "$1" -perm /077 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report private-open-perms "$1" "class $2; e.g. $hit"
}
check_name() {
    [[ $(basename "$1") =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-.+ ]] || report bad-name "$1" "want YYYY-MM-DD-slug"
}
check_data() {
    local d=$1 hit
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then report no-readme "$d" data
    else
        check_fields "$d/README.md" "$DATA_FIELDS"
        check_private_perms "$d" "$(field "$d/README.md" Privacy)"
    fi
    hit=$(find "$d" -perm /222 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report data-writable "$d" "e.g. $hit"
}
check_work() {
    local d=$1 status kind backup
    check_name "$d"
    [ -f "$d/README.md" ] || { report no-readme "$d" work; return; }
    check_fields "$d/README.md" "$WORK_FIELDS"
    check_private_perms "$d" "$(field "$d/README.md" Privacy)"
    status=$(field "$d/README.md" Status); kind=$(field "$d/README.md" Kind)
    # Bunya calls this field RDM; elsewhere Backup (RDM, OneDrive or GitHub).
    backup=$(field "$d/README.md" RDM); [ -n "$backup" ] || backup=$(field "$d/README.md" Backup)
    if [[ ${status,,} == finished* && ${kind,,} == consequential* ]]; then
        case "${backup,,}" in ""|none*|"<"*|tbd*|todo*) report no-backup "$d" "finished + consequential" ;; esac
    fi
}

for root in "${ROOTS[@]}"; do
    [ -d "$root" ] || { report no-root "$root" "not a directory"; continue; }
    for item in "$root"/* "$root"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        in_list "$b" "$TOP_ALLOWED" && continue
        if [ -L "$item" ]; then
            if [ -e "$item" ]; then report link-top "$item" "-> $(readlink "$item")"
            else report dangling-link "$item" "-> $(readlink "$item")"; fi
        elif in_list "$b" "$TOP_LEGACY"; then report legacy-top "$item" "being emptied"
        else report loose-top "$item" ""; fi
    done
    for proj in "$root"/projects/*/; do
        [ -d "$proj" ] || continue
        proj=${proj%/}
        for item in "$proj"/*; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            in_list "$(basename "$item")" "$PROJECT_ALLOWED" ||
                report legacy-in-project "$item" "not data/, work/, env/ or README.md"
        done
        for d in "$proj"/data/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_data "$d"; done
        for d in "$proj"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_work "$d"; done
    done
done

echo "--- summary"
total=0
for k in "${!count[@]}"; do printf '%s\t%s\n' "$k" "${count[$k]}"; done | sort
for k in "${!count[@]}"; do total=$(( total + count[$k] )); done
echo "findings: $total"
