#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "usage: $0 comments <base> [head] | branch <name> | pr <branch> <title> <base>" >&2
    exit 2
}

fail() {
    echo "error: $1" >&2
    exit 1
}

check_comments() {
    local base=$1 head=${2:-}
    local range=("$(git merge-base "$base" HEAD)")
    [[ -n $head ]] && range=("$base...$head")
    git diff --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ -U0 "${range[@]}" -- '*.swift' |
        awk -v today="$(date +%F)" '
        /^\+\+\+ / { file = substr($0, 7); sub(/\t$/, "", file); next }
        /^@@/ { split($3, start, ","); line = substr(start[1], 2) + 0; next }
        /^\+/ {
            text = substr($0, 2)
            whole = text ~ /^[ \t]*(\/\/|\/\*)/
            trailing = text ~ /[^ \t].*[ \t]\/\/([ \t]|$)/
            directive = text ~ /^[ \t]*\/\/[ \t]*swiftlint:/
            if ((whole || trailing) && !directive) {
                if (match(text, /keep: [^(]+ \(expires [0-9][0-9][0-9][0-9]-[01][0-9]-[0-3][0-9], approved by [^)]*[^ )][^)]*\)/)) {
                    date = substr(text, index(text, "(expires ") + 9, 10)
                    if (date < today) {
                        printf "%s:%d: keep comment expired on %s. Delete it, or renew it with a human approval.\n", file, line, date
                        failures++
                    }
                } else {
                    printf "%s:%d: new comment: %s\n", file, line, text
                    failures++
                }
            }
            line++
        }
        END {
            if (failures) {
                print "Say it in code instead: rename, extract a function, add a type, or add a test that fails without the behaviour."
                print "Only for platform behaviour the code cannot show, end the line with: keep: <reason> (expires YYYY-MM-DD, approved by <name>)"
                exit 1
            }
        }
    '
}

check_branch() {
    local pattern='^(feat|fix|refactor|docs|test|chore)/[a-z0-9]+(-[a-z0-9]+)*$'
    [[ $1 =~ $pattern ]] ||
        fail "branch '$1' must be <type>/<kebab-case>, with type feat, fix, refactor, docs, test or chore."
}

check_pr() {
    local branch=$1 title=$2 base=$3
    [[ $base == main ]] ||
        fail "PR base is '$base'. Branch from the latest main and target main; never stack PRs."
    check_branch "$branch"
    local type=${branch%%/*}
    [[ $title == "$type: "?* ]] ||
        fail "PR title must start with '$type: ' to match branch '$branch'. Got: '$title'"
}

case ${1:-} in
    comments) [[ $# -ge 2 && $# -le 3 ]] || usage; check_comments "${@:2}" ;;
    branch) [[ $# -eq 2 ]] || usage; check_branch "$2" ;;
    pr) [[ $# -eq 4 ]] || usage; check_pr "$2" "$3" "$4" ;;
    *) usage ;;
esac
