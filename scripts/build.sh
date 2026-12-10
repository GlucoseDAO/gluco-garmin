#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if [[ ${1:-} == --help ]]; then
    printf 'Usage: %s [SDK_DIR] [KEY_DER] [DEVICE|all]\n' "$0"
    printf 'Defaults come from CIQ_SDK, CIQ_KEY and CIQ_DEVICE. Builds the watch app and data field.\n'
    exit 0
fi
(( $# <= 3 )) || die "Use $0 --help for usage."
check_sdk "${1:-${CIQ_SDK:-}}"
device=${3:-${CIQ_DEVICE:-}}
if [[ $device == all ]]; then
    mapfile -t devices < <(targets)
else
    devices=("$device")
fi
for target in "${devices[@]}"; do
    check_device "$target" build
done
check_key "${2:-${CIQ_KEY:-}}"
need java
for target in "${devices[@]}"; do
    compile monkey.jungle "$target" "$project_root/bin/gluco-${target}.prg"
    compile field.jungle "$target" "$project_root/bin/gluco-field-${target}.prg"
done
