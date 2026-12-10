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
under_display "$project_root/scripts/test.sh" "$sdk" "$key" "$device"
need java
prg="$project_root/bin/gluco-test-${device}.prg"
compile monkey.jungle "$device" "$prg" -t
sim_log="$project_root/bin/test-${device}-sim.log"
test_log="$project_root/bin/test-${device}.log"
start_simulator
if ! timeout 120 "$sdk/bin/monkeydo" "$prg" "$device" -t 2>&1 | tee "$test_log"; then
    die "Test runner failed. See $test_log and $sim_log."
fi
if ! awk '
    /,PASSED \(passed=[1-9][0-9]*, failed=0[[:space:]]*, errors=0\)/ { passed=1 }
    /^Ran [1-9][0-9]* test/ { ran=1 }
    /[[:space:]]Pass[[:space:]]*$/ { passed_case=1 }
    /,FAILED \(/ || /[[:space:]](Fail|Error)[[:space:]]*$/ { failed=1 }
    END { exit !((passed || (ran && passed_case)) && !failed) }
' "$test_log"; then
    die "Run No Evil did not report a passing suite. See $test_log."
fi
