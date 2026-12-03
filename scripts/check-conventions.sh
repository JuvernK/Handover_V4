#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "usage: $0 comments <base> [head]" >&2
    exit 2
}

fail() {
    echo "error: $1" >&2
    exit 1
}

check_comments() {
    local base=$1 head=${2:-HEAD}
    git diff -U0 "$base...$head" -- '*.swift' | awk -v today="$(date +%F)" '
        /^\+\+\+ / { file = substr($0, 7); next }
        /^@@/ { split($3, start, ","); line = substr(start[1], 2) + 0; next }
        /^\+/ {
            text = substr($0, 2)
            if (text ~ /^[ \t]*(\/\/|\/\*)/ && text !~ /swiftlint:/) {
                marker = index(text, "keep: ")
                expiry = index(text, "(expires ")
                approval = index(text, ", approved by ")
                if (marker && expiry && approval > expiry) {
                    date = substr(text, expiry + 9, 10)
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


case ${1:-} in
    comments) [[ $# -ge 2 && $# -le 3 ]] || usage; check_comments "${@:2}" ;;
    *) usage ;;
esac
