#!/usr/bin/env bash
# Compares contract/ with the copies the phone apps test against.
#
#   check_contract_copies.sh <foulee checkout> <android checkout>
#
# Prints a Markdown report, one line per file that differs, and exits with 1
# when there is any. Prints nothing and exits with 0 otherwise.
set -euo pipefail

[ $# -eq 2 ] || { echo "Usage: $0 <foulee> <android>" >&2; exit 2; }

CONTRACT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/contract"
IOS="$1/FouleeDomainTests/References/Garmin"
ANDROID="$2/contract/garmin"
drift=0

# report <repository> <file> <what is wrong>
report() {
    echo "- $1: \`$2\` $3"
    drift=1
}

# compare <repository> <original> <copy>
compare() {
    local file
    file="$(basename "$2")"
    if [ ! -f "$3" ]; then
        report "$1" "$file" "is missing"
    elif ! cmp -s "$2" "$3"; then
        report "$1" "$file" "differs"
    fi
}

# leftovers <repository> <folder>: a copy whose original is gone.
leftovers() {
    local copy file
    for copy in "$2"/*.json; do
        file="$(basename "$copy")"
        [ -f "$copy" ] || continue
        [ -f "$CONTRACT/cases/$file" ] || [ -f "$CONTRACT/$file" ] || report "$1" "$file" "is no longer in the contract"
    done
}

for original in "$CONTRACT"/cases/*.json; do
    compare getfoulee/foulee "$original" "$IOS/$(basename "$original")"
    compare getfoulee/android "$original" "$ANDROID/$(basename "$original")"
done
# The iPhone pins the ids in GarminConnectIQConfigurationTests instead.
compare getfoulee/android "$CONTRACT/app-ids.json" "$ANDROID/app-ids.json"
leftovers getfoulee/foulee "$IOS"
leftovers getfoulee/android "$ANDROID"

exit "$drift"
