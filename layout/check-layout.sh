#!/bin/bash
# check-layout.sh: report folders that break the <root>/<project>/{data,work,env,previews}
# layout. Read-only: it never changes, moves or deletes anything. What each finding means
# and the config's settings: docs/03-folder-layout.md ("Checking it"); permissions: lines
# and group folders: docs/12-data-permissions.md. Config: layout/layout-conf finds it;
# start from layout/example.conf.
#
#   check-layout.sh                # all findings, serious first, then a summary
#   check-layout.sh --serious      # only the serious findings, then the summary
#   check-layout.sh --count        # just the number of serious findings
#   check-layout.sh [opts] <root>  # check these roots instead of the config's
#
# Each finding is one line: SEVERITY<TAB>KIND<TAB>path<TAB>detail. Serious kinds are in
# SERIOUS below; everything else is minor. Exit 0 unless the script itself fails
# (2: no config and no roots given, or outside a Slurm job where REQUIRE_SLURM=1).
set -u

mode=all
case "${1:-}" in --serious) mode=serious; shift ;; --count) mode=count; shift ;; esac

ROOTS=(); GROUP_ROOTS=(); TOP_CHECKS=(); CODE_ROOTS=(); REQUIRE_SLURM=0
HOME_ROOT=""; HOME_ALLOWED="README.md"; CODE_ALLOWED=".worktrees CLAUDE.md README.md"; OWNER_KEEPS=""
PROJECT_ALLOWED="data work env previews README.md"
conf=$("$(dirname "$(readlink -f "$0")")/layout-conf")
if [ -n "$conf" ]; then
    # shellcheck source=/dev/null
    . "$conf"
elif [ $# -eq 0 ]; then
    echo "check-layout.sh: no layout config (see layout/layout-conf) and no roots given" >&2; exit 2
fi

if [ "$REQUIRE_SLURM" = 1 ] && [ -z "${SLURM_JOB_ID:-}" ] && [ "${CHECK_LAYOUT_ALLOW_LOCAL:-0}" != 1 ]; then
    echo "check-layout.sh: run this inside a Slurm job, not on the login node" >&2
    exit 2
fi
in_list() { local w=$1; shift; for x in $1; do [ "$x" = "$w" ] && return 0; done; return 1; }
if [ $# -gt 0 ]; then ROOTS=("$@")
else for g in "${GROUP_ROOTS[@]}"; do in_list "$g" "${ROOTS[*]}" || ROOTS+=("$g"); done; fi

WORK_FIELDS="goal status updated kind"
DATA_FIELDS="what source manifest backup updated"
PROJECT_FIELDS="purpose status"
PRESETS="open access, derived only, group only, ethics-approved patient data, restricted"
STATUSES="active waiting parked done abandoned"
SERIOUS="no-readme no-permissions not-for-group no-backup no-root loose-top loose-home loose-code loose-project loose-preview"

declare -A count=()
serious_lines=(); minor_lines=()
kept() { in_list "$1" "$OWNER_KEEPS"; }  # the person keeps it here on purpose
report() { # kind path detail
    local line
    if in_list "$1" "$SERIOUS"; then line="serious	$1	$2	$3"; serious_lines+=("$line")
    else line="minor	$1	$2	$3"; minor_lines+=("$line"); fi
    count[$1]=$(( ${count[$1]:-0} + 1 ))
}

# read_readme FILE: fill F (lower-case keys) from the README's front matter (key: value
# lines between --- lines at the top). A README without front matter is no-fields; one in
# the format before front matter (Key: value lines under the title) is read and is old-format.
declare -A F=()
read_readme() {
    F=()
    local k v
    while IFS=$'\t' read -r k v; do F[$k]=$v; done < <(awk '
        function put(line,   k, v) {
            if (!match(line, /^[A-Za-z_][A-Za-z_ ]*:/)) return
            k = tolower(substr(line, 1, RLENGTH - 1)); v = substr(line, RLENGTH + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
            if (!(k in seen)) { seen[k] = 1; out[++n] = k "\t" v }
        }
        NR == 1 && /^---[ \t]*$/ { fm = 1; next }
        fm && /^---[ \t]*$/ { done = 1; exit }
        fm { put($0); next }
        /^(Goal|What|Purpose):/ { old = 1 }
        /^[A-Z][A-Za-z]*:/ { put($0) }
        END {
            if (!done && !old) { print "_nofm\t1"; exit }
            if (old) print "_old\t1"
            for (i = 1; i <= n; i++) print out[i]
        }' "$1")
    if [ -n "${F[_old]:-}" ]; then  # old names: RDM is now backup, Date is now updated, finished is done
        [ -z "${F[backup]:-}" ] && [ -n "${F[rdm]:-}" ] && F[backup]=${F[rdm]}
        [ -z "${F[updated]:-}" ] && [ -n "${F[date]:-}" ] && F[updated]=${F[date]}
        [[ ${F[status]:-} == finished* ]] && F[status]=done${F[status]#finished}
    fi
}

# blank VALUE: empty, or a template placeholder (<...>).
blank() { [ -z "$1" ] || [ "${1#<}" != "$1" ]; }
check_fields() { # readme fields
    local f v
    if [ -n "${F[_nofm]:-}" ]; then report no-fields "$1" "no front matter: not a layout README"; return; fi
    if [ -n "${F[_old]:-}" ]; then report old-format "$1" "Key: value lines; convert with migrate-readmes"; return; fi
    for f in $2; do
        v=${F[$f]:-}
        if [ -z "$v" ]; then report missing-field "$1" "$f"
        elif blank "$v"; then report unfilled-field "$1" "$f"; fi
    done
    v=${F[status]:-}
    if ! blank "$v" && ! in_list "${v%% *}" "$STATUSES"; then
        report bad-status "$1" "$v (want one of: $STATUSES)"
    fi
    v=${F[kind]:-}
    if ! blank "$v" && ! in_list "${v%% *}" "consequential throwaway"; then
        report bad-kind "$1" "$v (want consequential or throwaway)"
    fi
    v=${F[permissions]:-}
    if [ -n "$v" ] && blank "$v"; then
        report unfilled-field "$1" "permissions (fill it in, or delete the line if the folder holds no research data)"
    elif [ -n "$v" ] && [ -z "$(preset "$v")" ]; then
        report unknown-permissions "$1" "$v (want a preset first: $PRESETS, or ask)"
    fi
}
# preset PERMISSIONS: the preset a permissions: line starts with (text before the first
# ";", any "(...)" note dropped), or nothing if it isn't one.
preset() {
    local p=${1%%;*} x
    p=${p%%(*}; p=${p,,}
    p=${p#"${p%%[![:space:]]*}"}; p=${p%"${p##*[![:space:]]}"}
    for x in "open access" "derived only" "group only" "ethics-approved patient data" restricted ask; do
        [ "$p" = "$x" ] && { echo "$x"; return; }
    done
}
# check_group DIR PERMISSIONS: in a group root, data must be shareable in the group (Q3 yes).
# Q3 is the preset's (no for restricted, ask for ask or an unknown line, yes for the others)
# unless the line answers it after the preset. No line means no research data.
check_group() {
    [ "$group" = 1 ] && [ -n "$2" ] || return 0
    local q3 re='(^|[;,[:space:]])q3[[:space:]]+(yes|no|ask)'
    case $(preset "$2") in restricted) q3=no ;; ask|"") q3=ask ;; *) q3=yes ;; esac
    [[ ${2,,} =~ $re ]] && q3=${BASH_REMATCH[2]}
    [ "$q3" = yes ] && return 0
    local d=$1  # the exception: an owner-only folder from here up to the group root
    while [ "${d#"$root"}" != "$d" ]; do
        [ "$(stat -c %a "$d" 2>/dev/null | tail -c 3)" = 00 ] && return 0
        d=$(dirname "$d")
    done
    report not-for-group "$1" "permissions: $2; Q3 isn't yes, so it doesn't go in a group folder: move it to a personal one (home, user scratch), or make its project folder owner-only"
}
check_name() {
    [[ $(basename "$1") =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-.+ ]] || report bad-name "$1" "want YYYY-MM-DD-slug"
}
check_data() { # dir project-permissions
    local d=$1 hit perm
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then report no-readme "$d" data
    else
        read_readme "$d/README.md"
        check_fields "$d/README.md" "$DATA_FIELDS"
        perm=${F[permissions]:-$2}
        [ -z "$perm" ] && report no-permissions "$d" "a data folder holds research data: give it (or its project) a permissions: line (docs/12-data-permissions.md)"
        [ "$perm" != "$2" ] && check_group "$d" "$perm"
    fi
    hit=$(find "$d" -perm /222 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report data-writable "$d" "e.g. $hit: chmod -R a-w once it is complete"
}
check_work() { # dir project-permissions
    local d=$1 status kind backup
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then
        report no-readme "$d" work
        return
    fi
    report_envs "$d" work-env "envs go in the project's env/"
    read_readme "$d/README.md"
    check_fields "$d/README.md" "$WORK_FIELDS"
    [ "${F[permissions]:-$2}" != "$2" ] && check_group "$d" "${F[permissions]}"
    status=${F[status]:-}; kind=${F[kind]:-}; backup=${F[backup]:-}
    if [[ ${status,,} == done* && ${kind,,} == consequential* ]]; then
        if blank "$backup" || [[ ${backup,,} == none* ]]; then report no-backup "$d" "done + consequential"
        elif [[ ${backup,,} == pending* ]]; then report backup-pending "$d" "backup $backup"; fi
    fi
    [[ ${status,,} =~ ^(done|abandoned) ]] && [ -e "$d/tmp" ] &&
        report tmp-left "$d/tmp" "temporary files of finished work: delete them (finish-work)"
}

# report_envs DIR KIND DETAIL: each Python or conda environment in DIR (a few levels down).
report_envs() {
    local hit
    while IFS= read -r hit; do
        report "$2" "$(dirname "$hit")" "$3"
    done < <(find "$1" -maxdepth 4 \( -name pyvenv.cfg -o -name conda-meta \) -print 2>/dev/null)
}
# loose_item KIND PATH [DETAIL]: report something outside the layout; a link says where it points.
loose_item() {
    if [ -L "$2" ]; then report "$1" "$2" "a link -> $(readlink "$2"): fix what uses this path, then remove it"
    else report "$1" "$2" "${3:-}"; fi
}
# check_top KIND DIR ALLOWED [dirs|repos|nodots] [DETAIL]: report as KIND each item at DIR's
# top that isn't named in ALLOWED or kept by the person. Links are loose like anything else.
# dirs: plain folders are fine too; repos: git repos are fine; nodots: dot items aren't checked.
check_top() {
    local kind=$1 dir=$2 allowed=$3 also=${4:-} item b
    for item in "$dir"/* "$dir"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        { in_list "$b" "$allowed" || kept "$item"; } && continue
        [ "$also" = nodots ] && [ "${b#.}" != "$b" ] && continue
        if [ -d "$item" ] && [ ! -L "$item" ]; then
            [ "$also" = dirs ] && [ "${b#.}" = "$b" ] && continue
            [ "$also" = repos ] && [ -e "$item/.git" ] && continue
        fi
        loose_item "$kind" "$item" "${5:-}"
    done
}

# Settings from before 15 Dec 2026: no longer read.
for old in TOP_LEGACY WRITE_EXCEPTIONS TOP_ALLOWED SCRATCH_DIRS; do
    [ -n "${!old:-}" ] && report old-setting "${conf:-config}" "$old is no longer read: remove it (docs/03-folder-layout.md, Migrating)"
done

for root in "${ROOTS[@]}"; do
    group=0; in_list "$root" "${GROUP_ROOTS[*]}" && group=1
    [ -d "$root" ] || { report no-root "$root" "not a directory"; continue; }
    check_top loose-top "$root" README.md dirs
    for proj in "$root"/*/; do
        [ -d "$proj" ] && [ ! -L "${proj%/}" ] || continue
        proj=${proj%/}
        kept "$proj" && continue
        project_perm=""
        if [ -f "$proj/README.md" ]; then
            read_readme "$proj/README.md"
            check_fields "$proj/README.md" "$PROJECT_FIELDS"
            project_perm=${F[permissions]:-}
            blank "$project_perm" && project_perm=""
        else
            report no-readme "$proj" "project: say its purpose and status (and permissions, if it holds research data)"
        fi
        check_group "$proj" "$project_perm"
        check_top loose-project "$proj" "$PROJECT_ALLOWED" "" "not data/, work/, env/, previews/ or README.md"
        if [ -d "$proj/previews" ]; then
            [ -f "$proj/previews/README.md" ] || report no-preview-readme "$proj/previews" "list each preview: name, service (unit), port, URL path"
            check_top loose-preview "$proj/previews" README.md dirs "one folder per preview"
        fi
        for d in "$proj"/data/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_data "$d" "$project_perm"; done
        for d in "$proj"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_work "$d" "$project_perm"; done
        while IFS= read -r hit; do
            report broken-link "$hit" "points to $(readlink "$hit"), which is gone: delete the link"
        done < <(find "$proj" -xdev -mindepth 2 -xtype l -print 2>/dev/null)
    done
done

[ -n "$HOME_ROOT" ] && check_top loose-home "$HOME_ROOT" "$HOME_ALLOWED" nodots
for top in "${TOP_CHECKS[@]}"; do
    [ -d "${top%%|*}" ] || { report no-root "${top%%|*}" "TOP_CHECKS: not a directory"; continue; }
    check_top loose-top "${top%%|*}" "${top#*|}"
done
for code in "${CODE_ROOTS[@]}"; do
    [ -d "$code" ] || { report no-root "$code" "code root: not a directory"; continue; }
    check_top loose-code "$code" "$CODE_ALLOWED" repos "not a git repo; only repos go in a code folder"
done

if [ "$mode" = count ]; then echo "${#serious_lines[@]}"; exit 0; fi
[ ${#serious_lines[@]} -gt 0 ] && printf '%s\n' "${serious_lines[@]}"
[ "$mode" = all ] && [ ${#minor_lines[@]} -gt 0 ] && printf '%s\n' "${minor_lines[@]}"
echo "--- summary"
for k in "${!count[@]}"; do
    if in_list "$k" "$SERIOUS"; then printf 'serious\t%s\t%s\n' "$k" "${count[$k]}"
    else printf 'minor\t%s\t%s\n' "$k" "${count[$k]}"; fi
done | sort
echo "serious: ${#serious_lines[@]}  minor: ${#minor_lines[@]}"
