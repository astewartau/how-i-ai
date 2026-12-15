#!/bin/bash
# check-layout.sh: report folders that break the projects/<p>/{data,work,env}
# layout (how-i-ai repo, docs/03-folder-layout.md). Read-only: it never changes,
# moves or deletes anything.
#
#   check-layout.sh                # all findings, serious first, then a summary
#   check-layout.sh --serious      # only the serious findings, then the summary
#   check-layout.sh --count        # just the number of serious findings
#   check-layout.sh [opts] <root>  # check these roots instead of the config's
#
# Each finding is one line: SEVERITY<TAB>KIND<TAB>path<TAB>detail.
#   serious: no-readme, private-open-perms, data-writable, no-backup, no-root,
#            loose-top, loose-home, loose-code (only the person keeps things outside
#            the layout, and what they keep is listed in OWNER_KEEPS), scratch-env
#   minor:   everything else (blank or placeholder fields, names, links, legacy items,
#            envs inside work folders, undated or old scratch items)
# Exit 0 unless the script itself fails.
#
# Settings come from a config file: $CHECK_LAYOUT_CONF if set, otherwise the first of
# <host>.conf, <slurm cluster>.conf, default.conf in ~/.config/work-layout/
# (or $CHECK_LAYOUT_CONF_DIR). Variables (bash):
#   ROOTS            roots to check, e.g. ("$HOME/work")
#   TOP_ALLOWED      what may sit at the top of a root
#   TOP_LEGACY       allowed for now, reported as legacy-top. Each entry is a name
#                    or name:YYYY-MM-DD, the date it should be gone by; after that
#                    date it is reported as legacy-expired. Links can be listed too.
#                    Everything inside a legacy folder is listed as legacy-item, so
#                    an exception can't hide what piles up in it.
#   PROJECT_ALLOWED  what may sit in projects/<p>/
#   HOME_ROOT        optional: a home folder to check too (a cluster home, say).
#   HOME_ALLOWED     what may sit at the top of HOME_ROOT (dotfiles are not checked);
#                    TOP_LEGACY entries count there too; anything else is loose-home,
#                    and a .git there is home-git
#   HOME_DOT_FORBIDDEN  dot items in HOME_ROOT that are reported too, e.g. ".venvs"
#   CODE_ROOTS       optional: code folders, e.g. ("$HOME/code"). Each item there must
#                    be a git repo or listed in CODE_ALLOWED; anything else is loose-code
#   CODE_ALLOWED     non-repo items allowed in a code root (default: .worktrees ref
#                    ref-untrusted CLAUDE.md README.md)
#   SCRATCH_DIRS     optional: temporary folders, e.g. ("$HOME/work/scratch-large").
#                    Each item should be a dated folder (scratch-undated), younger than
#                    (SCRATCH_ALLOWED, default "README.md cache", are exempt),
#                    SCRATCH_MAX_DAYS (default 30; scratch-stale), and hold no Python
#                    or conda environment (scratch-env, serious)
#   OWNER_KEEPS      full paths the person keeps outside the layout on purpose; never
#                    reported. Only the person adds to it
#   REQUIRE_SLURM    1 on a cluster: refuse to run outside a job
#
# Envs (a folder holding pyvenv.cfg or conda-meta) inside work folders are reported as
# work-env: they belong in the project's env/.
#
# An outbox/ at the top of a root holds items waiting to go to their backup (RDM,
# say). Each item is a folder with a README saying what it is, where it goes and
# what it waits on (fields: what destination status updated).
set -u

mode=all
case "${1:-}" in --serious) mode=serious; shift ;; --count) mode=count; shift ;; esac

ROOTS=(); TOP_ALLOWED="projects README.md"; TOP_LEGACY=""; REQUIRE_SLURM=0
HOME_ROOT=""; HOME_ALLOWED="README.md"; HOME_DOT_FORBIDDEN=""
CODE_ROOTS=(); CODE_ALLOWED=".worktrees ref ref-untrusted CLAUDE.md README.md"
SCRATCH_DIRS=(); SCRATCH_MAX_DAYS=30; OWNER_KEEPS=""
SCRATCH_ALLOWED="README.md cache"
PROJECT_ALLOWED="data work env README.md"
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
[ $# -gt 0 ] && ROOTS=("$@")

WORK_FIELDS="goal status updated kind"
DATA_FIELDS="what source manifest backup updated"
PROJECT_FIELDS="purpose status privacy"
OUTBOX_FIELDS="what destination status updated"
STATUSES="active waiting parked done abandoned"
SERIOUS="no-readme private-open-perms data-writable no-backup no-root loose-top loose-home loose-code scratch-env"

declare -A count=()
serious_lines=(); minor_lines=()
in_list() { local w=$1; shift; for x in $1; do [ "$x" = "$w" ] && return 0; done; return 1; }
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
}
check_format() { # readme
    case $FORMAT in
        none) report no-fields "$1" "no front matter: not a layout README" ;;
        old)  report old-format "$1" "Key: value lines; convert with migrate-readmes" ;;
    esac
}
is_private() { case "${1,,}" in patient*|ukb*|private*) return 0 ;; *) return 1 ;; esac; }
check_private_perms() { # dir privacy
    is_private "$2" || return 0
    local hit
    hit=$(find "$1" -perm /077 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report private-open-perms "$1" "class $2; e.g. $hit"
}
check_name() {
    [[ $(basename "$1") =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-.+ ]] || report bad-name "$1" "want YYYY-MM-DD-slug"
}
check_data() { # dir project-privacy
    local d=$1 hit privacy
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then report no-readme "$d" data
    else
        read_readme "$d/README.md"
        check_format "$d/README.md"
        check_fields "$d/README.md" "$DATA_FIELDS"
        privacy=${F[privacy]:-$2}
        [ -z "$privacy" ] && report missing-field "$d/README.md" "privacy (here or in the project README)"
        check_private_perms "$d" "$privacy"
    fi
    hit=$(find "$d" -perm /222 ! -type l -print -quit 2>/dev/null)
    [ -n "$hit" ] && report data-writable "$d" "e.g. $hit"
}
check_work() { # dir project-privacy
    local d=$1 status kind backup
    check_name "$d"
    if [ ! -f "$d/README.md" ]; then
        report no-readme "$d" work
        check_private_perms "$d" "$2"
        return
    fi
    report_envs "$d" work-env "envs go in the project's env/"
    read_readme "$d/README.md"
    check_format "$d/README.md"
    check_fields "$d/README.md" "$WORK_FIELDS"
    check_private_perms "$d" "${F[privacy]:-$2}"
    status=${F[status]:-}; kind=${F[kind]:-}; backup=${F[backup]:-}
    if [[ ${status,,} =~ ^(done|finished) && ${kind,,} == consequential* ]]; then
        case "${backup,,}" in
            ""|none*|"<"*|tbd*|todo*) report no-backup "$d" "done + consequential" ;;
            pending*) report no-backup "$d" "done + consequential, backup $backup" ;;
        esac
    fi
}

# report_envs DIR KIND DETAIL: each Python or conda environment in DIR (a few levels down).
report_envs() {
    local hit
    while IFS= read -r hit; do
        report "$2" "$(dirname "$hit")" "$3"
    done < <(find "$1" -maxdepth 4 \( -name pyvenv.cfg -o -name conda-meta \) -print 2>/dev/null)
}

today=$(date +%F)
# legacy_until NAME: print the TOP_LEGACY date for NAME ("-" if it has none);
# fail if NAME isn't listed.
legacy_until() {
    local e
    for e in $TOP_LEGACY; do
        [ "${e%%:*}" = "$1" ] || continue
        if [ "$e" = "${e#*:}" ]; then echo -; else echo "${e#*:}"; fi
        return 0
    done
    return 1
}
check_outbox() { # dir
    local item
    for item in "$1"/*; do
        [ -e "$item" ] || continue
        [ "$(basename "$item")" = README.md ] && continue
        if [ ! -d "$item" ]; then report loose-outbox "$item" "put it in a dated folder with a README"; continue; fi
        check_name "$item"
        if [ ! -f "$item/README.md" ]; then report no-readme "$item" outbox; continue; fi
        read_readme "$item/README.md"
        check_format "$item/README.md"
        check_fields "$item/README.md" "$OUTBOX_FIELDS"
    done
}

for root in "${ROOTS[@]}"; do
    [ -d "$root" ] || { report no-root "$root" "not a directory"; continue; }
    for item in "$root"/* "$root"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        b=$(basename "$item")
        in_list "$b" "$TOP_ALLOWED" && continue
        kept "$item" && continue
        if until=$(legacy_until "$b"); then
            if [ "$until" = - ]; then report legacy-top "$item" "being emptied (no date)"
            elif [[ $until < $today ]]; then report legacy-expired "$item" "was to be gone by $until"
            else report legacy-top "$item" "until $until"; fi
            if [ -d "$item" ] && [ ! -L "$item" ]; then
                for sub in "$item"/* "$item"/.[!.]*; do
                    { [ -e "$sub" ] || [ -L "$sub" ]; } && [ "$(basename "$sub")" != README.md ] &&
                        report legacy-item "$sub" "inside exception $b"
                done
            fi
        elif [ -L "$item" ]; then
            if [ -e "$item" ]; then report link-top "$item" "-> $(readlink "$item")"
            else report dangling-link "$item" "-> $(readlink "$item")"; fi
        else report loose-top "$item" ""; fi
    done
    [ -d "$root/outbox" ] && check_outbox "$root/outbox"
    for proj in "$root"/projects/*/; do
        [ -d "$proj" ] || continue
        proj=${proj%/}
        project_privacy=""
        if [ -f "$proj/README.md" ]; then
            read_readme "$proj/README.md"
            check_format "$proj/README.md"
            check_fields "$proj/README.md" "$PROJECT_FIELDS"
            project_privacy=${F[privacy]:-}
            [ "${project_privacy#<}" != "$project_privacy" ] && project_privacy=""
            is_private "$project_privacy" && [ -n "$(find "$proj" -maxdepth 0 -perm /077)" ] &&
                report private-open-perms "$proj" "project class $project_privacy"
        else
            report no-project-readme "$proj" "say the project's purpose, status and privacy class"
        fi
        for item in "$proj"/*; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            in_list "$(basename "$item")" "$PROJECT_ALLOWED" ||
                report legacy-in-project "$item" "not data/, work/, env/ or README.md"
        done
        for d in "$proj"/data/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_data "$d" "$project_privacy"; done
        for d in "$proj"/work/*; do [ -d "$d" ] && [ ! -L "$d" ] && check_work "$d" "$project_privacy"; done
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
        if until=$(legacy_until "$b"); then
            if [ "$until" = - ]; then report legacy-top "$item" "being emptied (no date)"
            elif [[ $until < $today ]]; then report legacy-expired "$item" "was to be gone by $until"
            else report legacy-top "$item" "until $until"; fi
        else report loose-home "$item" ""; fi
    done
    [ -e "$HOME_ROOT/.git" ] && report home-git "$HOME_ROOT/.git" "every folder in home is inside this repo"
fi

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

cutoff=$(date -d "-${SCRATCH_MAX_DAYS} days" +%F)
for scratch in "${SCRATCH_DIRS[@]}"; do
    [ -d "$scratch" ] || continue
    for item in "$scratch"/* "$scratch"/.[!.]*; do
        [ -e "$item" ] || [ -L "$item" ] || continue
        kept "$item" && continue
        b=$(basename "$item")
        in_list "$b" "$SCRATCH_ALLOWED" && continue
        if [[ $b =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2})-.+ ]]; then
            [[ ${BASH_REMATCH[1]} < $cutoff ]] && report scratch-stale "$item" "older than $SCRATCH_MAX_DAYS days: delete it, or move what matters to a work folder"
        else
            report scratch-undated "$item" "want one YYYY-MM-DD-slug folder per piece of temporary work"
            [ -n "$(find "$item" -maxdepth 0 -mtime +"$SCRATCH_MAX_DAYS" 2>/dev/null)" ] &&
                report scratch-stale "$item" "unchanged for over $SCRATCH_MAX_DAYS days"
        fi
        [ -d "$item" ] && [ ! -L "$item" ] && report_envs "$item" scratch-env "an env in temporary space: rebuild it in the project's env/"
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
