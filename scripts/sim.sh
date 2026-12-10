#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if [[ ${1:-} == --help ]]; then
    printf 'Usage: %s [SDK_DIR] [DEVICE] [PRG] [SCREENSHOT_JPG]\n' "$0"
    printf 'Defaults come from CIQ_SDK, CIQ_DEVICE and the watch app PRG in bin/.\n'
    printf 'CIQ_DISMISS=1 presses Return before the capture, closing the simulator dialog "There is no\n'
    printf 'data connection" that a PRG sending to a phone raises (needs xdotool).\n'
    printf 'CIQ_GLANCE=1 opens the glance, CIQ_GLANCE=0 the full app (the simulator setting Glance Launch Mode).\n'
    exit 0
fi
(( $# <= 4 )) || die "Use $0 --help for usage."
check_sdk "${1:-${CIQ_SDK:-}}"
device=${2:-${CIQ_DEVICE:-}}
check_device "$device" sim
prg=${3:-"$project_root/bin/gluco-${device}.prg"}
shot=${4:-"$project_root/bin/gluco-${device}.jpg"}
[[ -f $prg ]] || die "PRG '$prg' is missing. Run scripts/build.sh first."
in_image "$project_root/scripts/sim.sh" "$sdk" "$device" "$prg" "$shot"
under_display "$project_root/scripts/sim.sh" "$sdk" "$device" "$prg" "$shot"
need java
if command -v magick >/dev/null 2>&1; then
    capture=(magick import)
else
    need import
    capture=(import)
fi

mkdir -p -- "$project_root/bin" "$(dirname -- "$shot")"
if [[ -n ${CIQ_GLANCE:-} ]]; then
    [[ $CIQ_GLANCE == [01] ]] || die "CIQ_GLANCE must be 0 (full app) or 1 (glance)."
    ini="$HOME/.Garmin/ConnectIQ/simulator.ini"
    touch -- "$ini"
    if grep -q '^Glance=' "$ini"; then
        sed -i "s/^Glance=.*/Glance=$CIQ_GLANCE/" "$ini"
    else
        printf 'Glance=%s\n' "$CIQ_GLANCE" >>"$ini"
    fi
fi
sim_log="$project_root/bin/screenshot-${device}-sim.log"
load_log="$project_root/bin/screenshot-${device}-load.log"
start_simulator
timeout 75 "$sdk/bin/monkeydo" "$prg" "$device" >"$load_log" 2>&1 &
load_pid=$!
# SDK 9.3.1's monkeydo keeps running and does not pass the app's output on, so the ready line may never come:
# capture after it, or after 20 seconds with monkeydo still running.
for ((attempt = 0; attempt < 45; attempt++)); do
    if awk '/Gluco Garmin display ready/ { ready=1 } END { exit !ready }' "$load_log" ||
        (( attempt >= 20 )); then
        if [[ ${CIQ_DISMISS:-} == 1 ]]; then
            need xdotool
            xdotool key Return
            sleep 2
        fi
        sleep 1
        "${capture[@]}" -window "$window_id" "$shot"
        printf 'Saved %s\n' "$shot"
        exit 0
    fi
    if ! kill -0 "$load_pid" 2>/dev/null; then
        wait "$load_pid" || die "monkeydo could not load the PRG. See $load_log and $sim_log."
        break
    fi
    sleep 1
done
die "The watch app did not report a frame. Use a gluco-DEVICE.prg build and see $load_log."
