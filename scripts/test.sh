#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if [[ ${1:-} == --help ]]; then
    printf 'Usage: %s [SDK_DIR] [KEY_DER] [DEVICE]\n' "$0"
    printf 'Defaults come from CIQ_SDK, CIQ_KEY and CIQ_DEVICE. Runs Run No Evil in the simulator.\n'
    exit 0
fi
(( $# <= 3 )) || die "Use $0 --help for usage."
check_sdk "${1:-${CIQ_SDK:-}}"
device=${3:-${CIQ_DEVICE:-}}
check_device "$device" sim
check_key "${2:-${CIQ_KEY:-}}"
in_image "$project_root/scripts/test.sh" "$sdk" "$key" "$device"
under_display "$project_root/scripts/test.sh" "$sdk" "$key" "$device"
need java
prg="$project_root/bin/gluco-test-${device}.prg"
compile test.jungle "$device" "$prg" -t
sim_log="$project_root/bin/test-${device}-sim.log"
test_log="$project_root/bin/test-${device}.log"
start_simulator
# SDK 9.3.1's monkeydo exits 1 after a passing suite, so its status only reports a timeout; the log decides.
status=0
timeout 120 "$sdk/bin/monkeydo" "$prg" "$device" -t 2>&1 | tee "$test_log" || status=$?
(( status != 124 )) || die "Test runner timed out. See $test_log and $sim_log."
if ! awk '
    /(^|,)PASSED \(passed=[1-9][0-9]*, failed=0[[:space:]]*, errors=0\)/ { passed=1 }
    /^Ran [1-9][0-9]* test/ { ran=1 }
    /[[:space:]](Pass|PASS)[[:space:]]*$/ { passed_case=1 }
    /(^|,)FAILED \(/ || /[[:space:]](Fail|FAIL|Error|ERROR)[[:space:]]*$/ { failed=1 }
    END { exit !((passed || (ran && passed_case)) && !failed) }
' "$test_log"; then
    die "Run No Evil did not report a passing suite (monkeydo status $status). See $test_log and $sim_log."
fi
