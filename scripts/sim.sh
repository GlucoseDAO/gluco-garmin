#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if [[ ${1:-} == --help ]]; then
    printf 'Usage: %s [SDK_DIR] [DEVICE] [PRG] [SCREENSHOT_JPG]\n' "$0"
    printf 'Defaults come from CIQ_SDK, CIQ_DEVICE and the watch app PRG in bin/.\n'
    printf 'CIQ_DISMISS=1 presses Return before the capture, closing the simulator dialog "There is no\n'
    printf 'data connection" that a PRG sending to a phone raises (needs xdotool).\n'
    printf 'CIQ_MESSAGE=FILE sends FILE as a phone app message after loading; @NOW@ and @NOW+-SECONDS@\n'
    printf 'become epoch milliseconds (needs xdotool).\n'
    printf 'CIQ_KEYS="KEY ..." presses each xdotool key in turn after that, CIQ_KEY_DELAY (3) s apart, before any message\n'
    printf '(Return is the select button; needs xdotool).\n'
    printf 'CIQ_GLANCE=1 opens the glance, CIQ_GLANCE=0 the full app (the simulator setting Glance Launch Mode).\n'
    printf 'CIQ_AFTER="KEY ..." presses keys the same way after the message.\n'
    printf 'CIQ_CLICKS="X,Y key:NAME ..." clicks those window points or presses keys after that, 2 s apart (the Data Fields menu).\n'
    printf 'CIQ_FRESH=1 clears the simulator'"'"'s stored app state first (all apps), so the app waits for phone data and no alarm is kept.\n'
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
[[ -z ${CIQ_MESSAGE:-} || -r $CIQ_MESSAGE ]] || die "CIQ_MESSAGE '$CIQ_MESSAGE' is not readable."

# Fill @NOW@ and @NOW+-SECONDS@ with epoch milliseconds, so a synthetic snapshot is fresh when it lands.
fill_times() {
    local text now token seconds
    text=$(<"$1")
    now=$(date +%s%3N)
    while [[ $text =~ @NOW([+-][0-9]+)?@ ]]; do
        token=${BASH_REMATCH[0]}
        seconds=${BASH_REMATCH[1]:-0}
        text=${text//"$token"/$((now + seconds * 1000))}
    done
    printf '%s' "$text"
}

# Simulation > Phone App Message, the message typed, OK. The menu sits at the same place in every simulator
# window; the dialog does not, so it is found by its title and clicked relative to its own geometry.
send_phone_message() {
    need xdotool
    local message dialog geometry dx dy dw dh
    message=$(fill_times "$1")
    xdotool mousemove 150 12 click 1
    sleep 2
    xdotool mousemove 230 262 click 1
    sleep 3
    dialog=$(xdotool search --onlyvisible --name '^Phone App Message$' | tail -1)
    [[ -n $dialog ]] || die "The simulator's Phone App Message dialog did not open."
    geometry=$(xdotool getwindowgeometry --shell "$dialog")
    dx=$(sed -n 's/^X=//p' <<<"$geometry"); dy=$(sed -n 's/^Y=//p' <<<"$geometry")
    dw=$(sed -n 's/^WIDTH=//p' <<<"$geometry"); dh=$(sed -n 's/^HEIGHT=//p' <<<"$geometry")
    xdotool mousemove $((dx + dw / 2)) $((dy + dh / 2)) click 1
    xdotool key ctrl+a
    xdotool type --delay 2 "$message"
    sleep 1
    xdotool mousemove $((dx + dw - 67)) $((dy + dh - 30)) click 1
    sleep 8
}

# Click each X,Y in $1 (window coordinates), or press each key:NAME, in turn, 2 s apart: the simulator's menus.
click_at() {
    local point
    need xdotool
    for point in $1; do
        if [[ $point == key:* ]]; then
            xdotool key "${point#key:}"
        else
            xdotool mousemove "${point%,*}" "${point#*,}" click 1
        fi
        sleep 2
    done
}

# Press each xdotool key in $1 in turn.
press() {
    local key
    need xdotool
    for key in $1; do
        xdotool key "$key"
        sleep "${CIQ_KEY_DELAY:-3}"
    done
}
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
if [[ ${CIQ_FRESH:-} == 1 ]]; then
    # The simulator keeps each PRG's storage here between runs; start from an empty one.
    prg_name=$(basename "$prg" .prg)
    rm -f /tmp/com.garmin.connectiq/GARMIN/APPS/DATA/"${prg_name^^}".{DAT,IDX,IMT}
    # A watch app's Application.Storage lives in the simulated device's system file, which the
    # simulator makes again when it is missing.
    rm -f /tmp/com.garmin.connectiq/GARMIN/sys.nfm
fi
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
        [[ -z ${CIQ_KEYS:-} ]] || press "$CIQ_KEYS"
        if [[ -n ${CIQ_MESSAGE:-} ]]; then
            send_phone_message "$CIQ_MESSAGE"
        fi
        [[ -z ${CIQ_AFTER:-} ]] || press "$CIQ_AFTER"
        [[ -z ${CIQ_CLICKS:-} ]] || click_at "$CIQ_CLICKS"
        sleep 1
        if [[ ${CIQ_SCREEN:-} == 1 ]]; then "${capture[@]}" -window root "$shot"; else "${capture[@]}" -window "$window_id" "$shot"; fi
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
