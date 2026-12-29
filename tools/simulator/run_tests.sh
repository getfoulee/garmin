#!/usr/bin/env bash
# Runs a unit-test build in the Connect IQ simulator, inside the container of
# this folder: ./build.sh run-tests calls it.
#
#   run_tests.sh <sdk> <prg> <device> <expected number of tests>
#
# monkeydo exits with 1 even when every test passes, so its report is read
# instead. The number of tests is checked too: a run that finds none, or stops
# halfway, is not a pass.
set -uo pipefail

SDK="$1" PRG="$2" DEVICE="$3" EXPECTED="$4"
ATTEMPTS=3
REPORT=/tmp/report.txt

export DISPLAY=:99
Xvfb "$DISPLAY" -screen 0 1280x1024x24 >/tmp/xvfb.log 2>&1 &
sleep 2

passed() {
    grep -Eq "^PASSED \(passed=$EXPECTED, failed=0, errors=0\)" "$REPORT"
}

for attempt in $(seq "$ATTEMPTS"); do
    # A new simulator each time: it keeps the last app loaded, and monkeydo
    # then hangs.
    LD_PRELOAD=/usr/local/lib/dialogs.so "$SDK/bin/simulator" >/tmp/simulator.log 2>&1 &
    simulator=$!
    sleep $((5 * attempt))

    timeout 90 "$SDK/bin/monkeydo" "$PRG" "$DEVICE" -t 2>&1 | tr -d '\r' >"$REPORT"
    kill "$simulator" 2>/dev/null
    wait "$simulator" 2>/dev/null

    if passed; then
        cat "$REPORT"
        exit 0
    fi
    # A verdict is final. Only a simulator that never gave one is tried again.
    grep -Eq '^(PASSED|FAILED) ' "$REPORT" && break
    echo "Essai $attempt sur $ATTEMPTS : le simulateur n'a pas rendu de verdict"
    cat "$REPORT"
done

cat "$REPORT"
echo
echo "Attendu : $EXPECTED tests, tous réussis."
tail -n 20 /tmp/simulator.log /tmp/xvfb.log
exit 1
