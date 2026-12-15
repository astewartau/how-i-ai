#!/bin/bash
# check-layout.sh: report folders that break the <root>/<project>/{data,work,env,previews}
# layout (how-i-ai repo, docs/03-folder-layout.md). Read-only: it never changes,
# moves or deletes anything.
#
#   check-layout.sh                # all findings, serious first, then a summary
#   check-layout.sh --serious      # only the serious findings, then the summary
#   check-layout.sh --count        # just the number of serious findings
#   check-layout.sh [opts] <root>  # check these roots instead of the config's
#
# Each finding is one line: SEVERITY<TAB>KIND<TAB>path<TAB>detail.
#   serious: no-readme, no-permissions, not-for-group, no-backup, no-root, loose-top, loose-home,
#            loose-code, loose-project (only the person keeps things outside the
#            layout, and what they keep is listed in OWNER_KEEPS; there are no other
#            exceptions, and a link at one of these tops is loose like anything else)
#   minor:   everything else (blank or placeholder fields, names, a writable data/
#            folder, backup: pending, broken links, envs inside work folders, previews
#            without a README, tmp/ left in finished work, settings that are no longer read)
# Working links inside a project's folders are fine; broken ones are reported.
# Exit 0 unless the script itself fails.
#
# Settings come from a config file: $CHECK_LAYOUT_CONF if set, otherwise the first of
# <host>.conf, <slurm cluster>.conf, default.conf in ~/.config/work-layout/
# (or $CHECK_LAYOUT_CONF_DIR). Variables (bash):
#   ROOTS            roots to check: folders that hold project folders, e.g. ("$HOME/projects").
#                    At a root's top only project folders and README.md belong; anything
#                    else (files, links, hidden items) is loose-top
#   PROJECT_ALLOWED  what may sit in a project folder (default: data work env previews README.md)
#   TOP_CHECKS       optional: other folders whose top is checked, each "DIR|allowed names",
#                    e.g. ("/scratch/user/$USER|projects cache tmp README.md"); anything
#                    else there is loose-top
#   HOME_ROOT        optional: a home folder to check too (a cluster home, say).
#   HOME_ALLOWED     what may sit at the top of HOME_ROOT (dotfiles are not checked);
#                    anything else is loose-home, and a .git there is home-git
#   HOME_DOT_FORBIDDEN  dot items in HOME_ROOT that are reported too, e.g. ".venvs"
#   CODE_ROOTS       optional: code folders, e.g. ("$HOME/code"). Each item there must
#                    be a git repo or listed in CODE_ALLOWED; anything else is loose-code
#   GROUP_ROOTS      optional: roots in folders the group shares (shared project space),
#                    e.g. ("/scratch/project/<space>/projects"); checked like ROOTS, and
#                    data there must be shareable in the group (see not-for-group below)
#   CODE_ALLOWED     non-repo items allowed in a code root (default: .worktrees ref
#                    ref-untrusted CLAUDE.md README.md)
#   OWNER_KEEPS      full paths the person keeps outside the layout on purpose; never
#                    reported. Only the person adds to it
#   REQUIRE_SLURM    1 on a cluster: refuse to run outside a job
#
# Envs (a folder holding pyvenv.cfg or conda-meta) inside work folders are reported as
# work-env: they belong in the project's env/. A work folder's tmp/ holds its temporary
# files; finish-work deletes it, so a tmp/ in done or abandoned work is tmp-left.
# A project's previews/ holds one folder per preview (what a preview service serves) and a
# README.md listing them (name, service, port, URL path); the folders need no README.
# A project README may list the repos it uses (repos:); that field is optional.
# A permissions: line belongs only on the README of a folder that holds research data
# (a dataset, or results derived from one): it names the data's preset
# (docs/12-data-permissions.md: open access, derived only, group only, ethics-approved
# patient data, or ask while undecided), then any answers that differ, separated by ";".
# A project that holds no research data (a talk, a grant application) has no line; a work
# or data folder has its own only when it differs from the project's. A missing line is
# not a finding by itself, with one exception: a data/ folder always holds research data,
# so a data folder with no line of its own and none from its project is no-permissions.
# A line that doesn't start with a preset is unknown-permissions (minor) and counts as ask.
# File modes are never checked or changed (only the read-only data/ folders above). The one
# rule about where data sits: in a GROUP_ROOTS root, a folder whose line doesn't allow
# sharing in the group (Q3 isn't yes: the ask preset, an unknown line, or "Q3 no"/"Q3 ask")
# is not-for-group, unless it or a folder above it in that root is owner-only (no access
# for group or others: the one exception, set once by hand). Personal roots need nothing.
set -u

mode=all
case "${1:-}" in --serious) mode=serious; shift ;; --count) mode=count; shift ;; esac

ROOTS=(); GROUP_ROOTS=(); TOP_CHECKS=(); TOP_ALLOWED=""; TOP_LEGACY=""; WRITE_EXCEPTIONS=""; REQUIRE_SLURM=0
HOME_ROOT=""; HOME_ALLOWED="README.md"; HOME_DOT_FORBIDDEN=""
CODE_ROOTS=(); CODE_ALLOWED=".worktrees ref ref-untrusted CLAUDE.md README.md"
SCRATCH_DIRS=(); OWNER_KEEPS=""
PROJECT_ALLOWED="data work env previews README.md"
conf=${CHECK_LAYOUT_CONF:-}
if [ -z "$conf" ]; then
    dir=${CHECK_LAYOUT_CONF_DIR:-$HOME/.config/work-layout}
    host=$(hostname -s 2>/dev/null || uname -n); host=${host%%.*}
    for name in "$host" "${SLURM_CLUSTER_NAME:-}" default; do
        [ -n "$name" ] && [ -f "$dir/$name.conf" ] && { conf=$dir/$name.conf; break; }
    done
fi
if [ -n "$conf" ]; then
    # shellcheck source=/dev/null
    . "$conf"
elif [ $# -eq 0 ]; then
    echo "check-layout.sh: no config (see the header) and no roots given" >&2; exit 2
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
PRESETS="open access, derived only, group only, ethics-approved patient data"
STATUSES="active waiting parked done abandoned"
SERIOUS="no-readme no-permissions not-for-group no-backup no-root loose-top loose-home loose-code loose-project"

declare -A count=()
serious_lines=(); minor_lines=()
kept() { in_list "$1" "$OWNER_KEEPS"; }  # the person keeps it here on purpose
report() { # kind path detail
    local line
    if in_list "$1" "$SERIOUS"; then line="serious	$1	$2	$3"; serious_lines+=("$line")
    else line="minor	$1	$2	$3"; minor_lines+=("$line"); fi
    count[$1]=$(( ${count[$1]:-0} + 1 ))
}

# read_readme FILE: fill F (lower-case keys) from the README's front matter
# (key: value lines between --- lines). READMEs from before the front matter
# (Key: value lines under the title) are read too and reported as old-format.
declare -A F=()
FORMAT=none
read_readme() {
    F=(); FORMAT=none
    local k v
    while IFS=$'\t' read -r k v; do
        if [ "$k" = "@format" ]; then FORMAT=$v; else F[$k]=$v; fi
    done < <(awk '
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
            fmt = done ? "new" : (old ? "old" : "none")
            if (fmt == "none") n = 0
            print "@format\t" fmt
            for (i = 1; i <= n; i++) print out[i]
        }' "$1")
    if [ "$FORMAT" = old ]; then  # old names: RDM is now backup, Date is now updated
        [ -z "${F[backup]:-}" ] && [ -n "${F[rdm]:-}" ] && F[backup]=${F[rdm]}
        [ -z "${F[updated]:-}" ] && [ -n "${F[date]:-}" ] && F[updated]=${F[date]}
    fi
}

check_fields() { # readme fields
    local f v
    for f in $2; do
        v=${F[$f]:-}
        if [ -z "$v" ]; then report missing-field "$1" "$f"
        elif [ "${v#<}" != "$v" ]; then report unfilled-field "$1" "$f"; fi
    done
    v=${F[status]:-}
    if [ "$FORMAT" = new ] && [ -n "$v" ] && [ "${v#<}" = "$v" ] && ! in_list "${v%% *}" "$STATUSES"; then
        report bad-status "$1" "$v (want one of: $STATUSES)"
    fi
    v=${F[kind]:-}
    if [ "$FORMAT" = new ] && [ -n "$v" ] && [ "${v#<}" = "$v" ] && ! in_list "${v%% *}" "consequential throwaway"; then
        report bad-kind "$1" "$v (want consequential or throwaway)"
    fi
    v=${F[permissions]:-}
    if [ "$FORMAT" = new ] && [ "${v#<}" != "$v" ]; then
        report unfilled-field "$1" "permissions (fill it in, or delete the line if the folder holds no research data)"
    elif [ "$FORMAT" = new ] && [ -n "$v" ] && [ -z "$(preset "$v")" ]; then
        report unknown-permissions "$1" "$v (want a preset first: $PRESETS, or ask)"
    fi
}
check_format() { # readme
    case $FORMAT in
        none) report no-fields "$1" "no front matter: not a layout README" ;;
        old)  report old-format "$1" "Key: value lines; convert with migrate-readmes" ;;
    esac
}
# preset PERMISSIONS: the preset a permissions: line starts with (text before the first
# ";", any "(...)" note dropped), or nothing if it isn't one.
preset() {
    local p=${1%%;*} x
    p=${p%%(*}; p=${p,,}
    p=${p#"${p%%[![:space:]]*}"}; p=${p%"${p##*[![:space:]]}"}
    for x in "open access" "derived only" "group only" "ethics-approved patient data" ask; do
        [ "$p" = "$x" ] && { echo "$x"; return; }
    done
}
# check_group DIR PERMISSIONS: in a group root, data must be shareable in the group (Q3 yes).
# No line means no research data; an unknown line counts as ask.
check_group() {
    [ "$group" = 1 ] && [ -n "$2" ] || return 0
    local p q3='(^|[;,[:space:]])q3[[:space:]]+(no|ask)'
    p=$(preset "$2")
    [ -n "$p" ] && [ "$p" != ask ] && ! [[ ${2,,} =~ $q3 ]] && return 0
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
        check_format "$d/README.md"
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
    check_format "$d/README.md"
    check_fields "$d/README.md" "$WORK_FIELDS"
    [ "${F[permissions]:-$2}" != "$2" ] && check_group "$d" "${F[permissions]}"
    status=${F[status]:-}; kind=${F[kind]:-}; backup=${F[backup]:-}
    if [[ ${status,,} =~ ^(done|finished) && ${kind,,} == consequential* ]]; then
        case "${backup,,}" in
            ""|none*|"<"*|tbd*|todo*) report no-backup "$d" "done + consequential" ;;
            pending*) report backup-pending "$d" "backup $backup" ;;
        esac
    fi
    [[ ${status,,} =~ ^(done|finished|abandoned) ]] && [ -e "$d/tmp" ] &&
        report tmp-left "$d/tmp" "temporary files of finished work: delete them (finish-work)"
}
check_previews() { # dir: README.md (a table of the previews) and one folder per preview
    local item
    [ -f "$1/README.md" ] || report no-preview-readme "$1" "list each preview: name, service (unit), port, URL path"
    for item in "$1"/*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        [ "$(basename "$item")" = README.md ] && continue
        kept "$item" && continue
        [ -d "$item" ] && [ ! -L "$item" ] || loose_item loose-preview "$item"
    done
}
# check_top DIR ALLOWED: anything at DIR's top that isn't allowed is loose-top.
check_top() {
    local item
    for item in "$1"/* "$1"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        in_list "$(basename "$item")" "$2" && continue
        kept "$item" && continue
        loose_item loose-top "$item"
    done
}

# report_envs DIR KIND DETAIL: each Python or conda environment in DIR (a few levels down).
report_envs() {
    local hit
    while IFS= read -r hit; do
        report "$2" "$(dirname "$hit")" "$3"
    done < <(find "$1" -maxdepth 4 \( -name pyvenv.cfg -o -name conda-meta \) -print 2>/dev/null)
}

# loose_item KIND PATH: report something outside the layout; a link says where it points.
loose_item() {
    if [ -L "$2" ]; then report "$1" "$2" "a link -> $(readlink "$2"): fix what uses this path, then remove it"
    else report "$1" "$2" ""; fi
}
# Settings from before 15 Dec 2026, when dated exceptions were dropped: no longer read.
[ -n "$TOP_LEGACY" ] && report old-setting "${conf:-config}" "TOP_LEGACY is no longer read: remove it (its items are reported as loose)"
[ -n "$WRITE_EXCEPTIONS" ] && report old-setting "${conf:-config}" "WRITE_EXCEPTIONS is no longer read: remove it (put lasting places in WRITE_ALLOWED)"
# Settings from before the layout of 15 Dec 2026 (roots hold project folders; no scratch or outbox).
[ -n "$TOP_ALLOWED" ] && report old-setting "${conf:-config}" "TOP_ALLOWED is no longer read: a root holds only project folders and README.md (other tops: TOP_CHECKS)"
[ ${#SCRATCH_DIRS[@]} -gt 0 ] && report old-setting "${conf:-config}" "SCRATCH_DIRS is no longer read: temporary files go in the work folder's tmp/"

for root in "${ROOTS[@]}"; do
    group=0; in_list "$root" "${GROUP_ROOTS[*]}" && group=1
    [ -d "$root" ] || { report no-root "$root" "not a directory"; continue; }
    for item in "$root"/* "$root"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        [ "$b" = README.md ] && continue
        kept "$item" && continue
        [ -d "$item" ] && [ ! -L "$item" ] && [ "${b#.}" = "$b" ] && continue  # a project
        loose_item loose-top "$item"
    done
    for proj in "$root"/*/; do
        [ -d "$proj" ] && [ ! -L "${proj%/}" ] || continue
        proj=${proj%/}
        kept "$proj" && continue
        project_perm=""
        if [ -f "$proj/README.md" ]; then
            read_readme "$proj/README.md"
            check_format "$proj/README.md"
            check_fields "$proj/README.md" "$PROJECT_FIELDS"
            project_perm=${F[permissions]:-}
            [ "${project_perm#<}" != "$project_perm" ] && project_perm=""
        else
            report no-project-readme "$proj" "say the project's purpose and status (and permissions, if it holds research data)"
        fi
        check_group "$proj" "$project_perm"
        for item in "$proj"/*; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            in_list "$(basename "$item")" "$PROJECT_ALLOWED" || kept "$item" ||
                report loose-project "$item" "not data/, work/, env/, previews/ or README.md"
        done
        [ -d "$proj/previews" ] && check_previews "$proj/previews"
        for d in "$proj"/data/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_data "$d" "$project_perm"; done
        for d in "$proj"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_work "$d" "$project_perm"; done
        while IFS= read -r hit; do
            report broken-link "$hit" "points to $(readlink "$hit"), which is gone: delete the link"
        done < <(find "$proj" -xdev -mindepth 2 -xtype l -print 2>/dev/null)
    done
done

if [ -n "$HOME_ROOT" ]; then
    dots=()
    for b in $HOME_DOT_FORBIDDEN; do dots+=("$HOME_ROOT/$b"); done
    for item in "$HOME_ROOT"/* "${dots[@]}"; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        in_list "$b" "$HOME_ALLOWED" && continue
        kept "$item" && continue
        loose_item loose-home "$item"
    done
    [ -e "$HOME_ROOT/.git" ] && report home-git "$HOME_ROOT/.git" "every folder in home is inside this repo"
fi

for top in "${TOP_CHECKS[@]}"; do
    [ -d "${top%%|*}" ] || { report no-root "${top%%|*}" "TOP_CHECKS: not a directory"; continue; }
    check_top "${top%%|*}" "${top#*|}"
done

for code in "${CODE_ROOTS[@]}"; do
    [ -d "$code" ] || { report no-root "$code" "code root: not a directory"; continue; }
    for item in "$code"/* "$code"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        in_list "$b" "$CODE_ALLOWED" && continue
        kept "$item" && continue
        [ -d "$item" ] && [ -e "$item/.git" ] && continue
        report loose-code "$item" "not a git repo; only repos go in a code folder"
    done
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
