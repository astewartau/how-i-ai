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

# The presets and each one's Q3 answer (may the group see it?), from the table in
# docs/12-data-permissions.md ("Presets"). ask means the preset isn't decided.
declare -A PRESET_Q3=(
    ["open access"]=yes ["derived only"]=yes ["group only"]=yes
    ["ethics-approved patient data"]=yes [restricted]=no [ask]=ask
)
PRESETS=$(for x in "${!PRESET_Q3[@]}"; do [ "$x" = ask ] || echo "$x"; done | sort | paste -sd, | sed 's/,/, /g')

mode=all
case "${1:-}" in --serious) mode=serious; shift ;; --count) mode=count; shift ;; esac

ROOTS=(); GROUP_ROOTS=(); TOP_CHECKS=(); CODE_ROOTS=(); REQUIRE_SLURM=0
CODE_ALLOWED=".worktrees CLAUDE.md README.md"; OWNER_KEEPS=()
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
in_list() { local w=$1; shift; for x in $1; do [ "$x" = "$w" ] && return 0; done; return 1; }  # in a list of words
in_array() { local w=$1 x; shift; for x in "$@"; do [ "$x" = "$w" ] && return 0; done; return 1; }  # one of the arguments
if [ $# -gt 0 ]; then ROOTS=("$@")
else for g in "${GROUP_ROOTS[@]}"; do in_array "$g" "${ROOTS[@]}" || ROOTS+=("$g"); done; fi

WORK_FIELDS="goal status updated kind"
DATA_FIELDS="what source manifest backup updated"
PROJECT_FIELDS="purpose status"
STATUSES="active waiting parked done abandoned"
SERIOUS="no-readme no-permissions open-to-group no-backup no-root loose-top loose-home loose-code loose-project loose-preview"

declare -A count=()
serious_lines=(); minor_lines=()
kept() { in_array "$1" "${OWNER_KEEPS[@]}"; }  # the person keeps it here on purpose
report() { # kind path detail
    local line
    if in_list "$1" "$SERIOUS"; then line="serious	$1	$2	$3"; serious_lines+=("$line")
    else line="minor	$1	$2	$3"; minor_lines+=("$line"); fi
    count[$1]=$(( ${count[$1]:-0} + 1 ))
}

# load_front_matter ROOT: read the front matter (key: value lines between --- lines at the
# top) of every project, work and data README in ROOT with one awk, into FM (README path ->
# "key<TAB>value" lines, lower-case keys). A README without front matter gets _nofm.
# read_readme FILE: fill F from FM. Starting a process per folder is what makes a big
# layout slow, so the loops below start as few as they can.
declare -A FM=() F=()
load_front_matter() {
    local files=() f k v
    FM=()
    for f in "$1"/*/README.md "$1"/*/data/*/README.md "$1"/*/work/*/README.md; do [ -f "$f" ] && files+=("$f"); done
    [ ${#files[@]} -gt 0 ] || return 0
    while IFS=$'\t' read -r f k v; do FM[$f]+=$k$'\t'$v$'\n'; done < <(awk '
        function flush(i) {
            if (file == "") return
            if (done) for (i = 1; i <= n; i++) print file "\t" out[i]; else print file "\t_nofm\t1"
            file = ""
        }
        FNR == 1 {
            flush(); file = FILENAME; done = n = 0; split("", seen)
            if (/^---[ \t]*$/) next
            flush(); nextfile
        }
        /^---[ \t]*$/ { done = 1; flush(); nextfile }
        match($0, /^[A-Za-z_][A-Za-z_ ]*:/) {
            k = tolower(substr($0, 1, RLENGTH - 1)); v = substr($0, RLENGTH + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
            if (!(k in seen)) { seen[k] = 1; out[++n] = k "\t" v }
        }
        END { flush() }' "${files[@]}")
}
read_readme() {
    F=()
    local k v
    while IFS=$'\t' read -r k v; do [ -n "$k" ] && F[$k]=$v; done <<<"${FM[$1]:-_nofm$'\t'1}"
}

# blank VALUE: empty, or a template placeholder (<...>).
blank() { [ -z "$1" ] || [ "${1#<}" != "$1" ]; }
check_fields() { # readme fields [what an unfilled permissions: line needs]
    local f v pre
    if [ -n "${F[_nofm]:-}" ]; then report no-fields "$1" "no front matter: not a layout README"; return; fi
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
        report unfilled-field "$1" "permissions (${3:-fill it in, or delete the line if the folder holds no research data})"
    elif [ -n "$v" ] && ! preset "$v"; then
        report unknown-permissions "$1" "$v (want a preset first: $PRESETS, or ask)"
    fi
}
# preset PERMISSIONS: set pre to the preset a permissions: line starts with (text before the
# first ";", any "(...)" note dropped); fails, with pre empty, if it isn't one.
preset() {
    local p=${1%%;*}
    p=${p%%(*}; p=${p,,}
    p=${p#"${p%%[![:space:]]*}"}; p=${p%"${p##*[![:space:]]}"}
    pre=""
    [ -n "$p" ] && [ -n "${PRESET_Q3[$p]:-}" ] && pre=$p
}
# check_group DIR PERMISSIONS: in a group root, data the group may not see (Q3 isn't yes) needs
# its folder, or a folder above it in the root, closed to the group (no group or other
# permissions). Q3 is the preset's (PRESET_Q3; ask for an unknown line) unless the line
# answers it after the preset. No line means no research data.
check_group() {
    [ "$group" = 1 ] && [ -n "$2" ] || return 0
    local q3 d pre re='(^|[;,[:space:]])q3[[:space:]]+(yes|no|ask)'
    preset "$2"; q3=${pre:+${PRESET_Q3[$pre]}}; q3=${q3:-ask}
    [[ ${2,,} =~ $re ]] && q3=${BASH_REMATCH[2]}
    [ "$q3" = yes ] && return 0
    for d in "$1" "${1%/*}" "${1%/*/*}"; do  # the folder, its parent and its project
        [ "${d#"$root"/}" != "$d" ] && (( (0$(stat -c %a "$d") & 077) == 0 )) && return 0
    done
    report open-to-group "$1" "permissions: $2; Q3 isn't yes, so close it to the group: chmod -R go-rwx $1"
}
check_name() {
    [[ ${1##*/} =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-.+ ]] || report bad-name "$1" "want YYYY-MM-DD-slug"
}
# own_perm PROJECT-PERMISSIONS: set perm to the folder's own permissions: line (in F), or its
# project's when it has none or only a placeholder.
own_perm() { if blank "${F[permissions]:-}"; then perm=$1; else perm=${F[permissions]}; fi; }
check_data() { # dir project-permissions
    local d=$1 hit perm unfilled
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then report no-readme "$d" data
    else
        read_readme "$d/README.md"
        if [ -n "$2" ]; then unfilled="delete the line: the project's covers it"
        else unfilled="fill it in: a data folder always holds research data"; fi
        check_fields "$d/README.md" "$DATA_FIELDS" "$unfilled"
        own_perm "$2"
        [ -z "$perm" ] && report no-permissions "$d" "a data folder holds research data: give it (or its project) a permissions: line (docs/12-data-permissions.md)"
        [ "$perm" != "$2" ] && check_group "$d" "$perm"
    fi
    hit=$(find "$d" -perm /222 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report data-writable "$d" "e.g. $hit: chmod -R a-w once it is complete"
}
check_work() { # dir project-permissions
    local d=$1 status kind backup perm
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then
        report no-readme "$d" work
        return
    fi
    report_envs "$d"
    read_readme "$d/README.md"
    check_fields "$d/README.md" "$WORK_FIELDS"
    own_perm "$2"
    [ "$perm" != "$2" ] && check_group "$d" "$perm"
    status=${F[status]:-}; kind=${F[kind]:-}; backup=${F[backup]:-}
    if [[ ${status,,} == done* && ${kind,,} == consequential* ]]; then
        if blank "$backup" || [[ ${backup,,} == none* ]]; then report no-backup "$d" "done + consequential"
        elif [[ ${backup,,} == pending* ]]; then report backup-pending "$d" "backup $backup"; fi
    fi
    [[ ${status,,} =~ ^(done|abandoned) ]] && [ -e "$d/tmp" ] &&
        report tmp-left "$d/tmp" "temporary files of finished work: delete them (finish-work)"
}

# find_envs PROJECT: find each Python or conda environment (a few levels down) in the
# project's work folders that have a README, with one find, into ENVS (work folder -> what
# marks each environment, one per line). report_envs DIR: report DIR's as work-env.
declare -A ENVS=()
find_envs() {
    local starts=() d hit rest
    ENVS=()
    for d in "$1"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && [ -f "$d/README.md" ] && starts+=("$d"); done
    [ ${#starts[@]} -gt 0 ] || return 0
    while IFS= read -r hit; do
        rest=${hit#"$1/work/"}
        ENVS[$1/work/${rest%%/*}]+=$hit$'\n'
    done < <(find "${starts[@]}" -maxdepth 4 \( -name pyvenv.cfg -o -name conda-meta \) -print 2>/dev/null)
}
report_envs() {
    local hit
    while IFS= read -r hit; do
        [ -n "$hit" ] && report work-env "${hit%/*}" "envs go in the project's env/"
    done <<<"${ENVS[$1]:-}"
}
# loose_item KIND PATH [DETAIL]: report something outside the layout; a link says where it points.
loose_item() {
    if [ -L "$2" ]; then report "$1" "$2" "a link -> $(readlink "$2"): fix what uses this path, then remove it"
    else report "$1" "$2" "${3:-}"; fi
}
# check_top KIND DIR ALLOWED [OPTIONS] [DETAIL]: report as KIND each item at DIR's top that
# isn't named in ALLOWED or kept by the person. Links are loose like anything else. OPTIONS
# combine with |: dirs: plain folders are fine too; repos: git repos are fine; nodots: dot
# items aren't checked.
check_top() {
    local kind=$1 dir=$2 allowed=$3 also="|${4:-}|" item b
    for item in "$dir"/* "$dir"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=${item##*/}
        { in_list "$b" "$allowed" || kept "$item"; } && continue
        [[ $also == *"|nodots|"* ]] && [ "${b#.}" != "$b" ] && continue
        if [ -d "$item" ] && [ ! -L "$item" ]; then
            [[ $also == *"|dirs|"* ]] && [ "${b#.}" = "$b" ] && continue
            [[ $also == *"|repos|"* ]] && [ -e "$item/.git" ] && continue
        fi
        loose_item "$kind" "$item" "${5:-}"
    done
}

for root in "${ROOTS[@]}"; do
    group=0; in_array "$root" "${GROUP_ROOTS[@]}" && group=1
    [ -d "$root" ] || { report no-root "$root" "not a directory"; continue; }
    load_front_matter "$root"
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
        find_envs "$proj"
        check_top loose-project "$proj" "$PROJECT_ALLOWED" "" "not data/, work/, env/, previews/ or README.md"
        if [ -d "$proj/previews" ]; then
            [ -f "$proj/previews/README.md" ] || report no-preview-readme "$proj/previews" "list each preview: name, service (unit), port, URL path"
            check_top loose-preview "$proj/previews" README.md dirs "one folder per preview"
        fi
        for sub in data work; do
            [ -d "$proj/$sub" ] && check_top loose-project "$proj/$sub" "" dirs "only dated folders go in $sub/"
        done
        for d in "$proj"/data/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_data "$d" "$project_perm"; done
        for d in "$proj"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_work "$d" "$project_perm"; done
        while IFS= read -r hit; do
            report broken-link "$hit" "points to $(readlink "$hit"), which is gone: delete the link"
        done < <(find "$proj" -xdev -mindepth 2 -xtype l -print 2>/dev/null)
    done
done

# TOP_CHECKS entries: "DIR|ALLOWED[|OPTION...]", options dirs, repos and nodots, which combine
# (check_top); home's items are loose-home.
for top in "${TOP_CHECKS[@]}"; do
    IFS='|' read -r dir allowed also <<<"$top"
    [ -d "$dir" ] || { report no-root "$dir" "TOP_CHECKS: not a directory"; continue; }
    kind=loose-top; [ "$(readlink -f "$dir")" = "$(readlink -f "$HOME")" ] && kind=loose-home
    check_top "$kind" "$dir" "$allowed" "$also"
done
for code in "${CODE_ROOTS[@]}"; do
    [ -d "$code" ] || { report no-root "$code" "code root: not a directory"; continue; }
    check_top loose-code "$code" "$CODE_ALLOWED" dirs "only folders go in a code folder"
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
