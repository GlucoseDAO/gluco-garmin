#!/usr/bin/env bash

project_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

check_sdk() {
    [[ -n ${1:-} && -x $1/bin/monkeyc ]] ||
        die "Set CIQ_SDK or pass the Connect IQ SDK directory containing bin/monkeyc."
    sdk=$(cd -- "$1" && pwd)
}

check_key() {
    [[ -n ${1:-} && -f $1 && -r $1 ]] ||
        die "Set CIQ_KEY or pass a readable developer key in DER format."
    key=$(cd -- "$(dirname -- "$1")" && pwd)/$(basename -- "$1")
}

targets() {
    sed -n 's/^[[:space:]]*<iq:product id="\([^"]*\)".*/\1/p' "$project_root/manifest.xml"
}

check_device() {
    local device=$1 mode=$2
    local profiles="${HOME}/.Garmin/ConnectIQ/Devices"
    [[ -n $device ]] || die "Pass a device ID or set CIQ_DEVICE."
    targets | awk -v device="$device" '$0 == device {found=1} END {exit !found}' ||
        die "Unsupported device '$device'. Choose from: $(targets | paste -sd ' ' -)."
    if [[ ! -r $profiles/$device/compiler.json ||
        ( $mode == sim && ! -r $profiles/$device/simulator.json ) ]]; then
        die "Missing Connect IQ device files for '$device' in $profiles. Sign in to Garmin SDK Manager with a Garmin account, install this device profile, and retry."
    fi
}

need() {
    command -v "$1" >/dev/null 2>&1 || die "Install '$1' and put it on PATH."
}

compile() {
    local jungle=$1 device=$2 output=$3
    shift 3
    mkdir -p -- "$project_root/bin"
    "$sdk/bin/monkeyc" -w -f "$project_root/$jungle" -d "$device" -y "$key" -o "$output" "$@"
}

# Re-run the calling script inside an Apptainer image when CIQ_IMAGE names one, for hosts whose C library is
# older than the simulator needs. The image must hold Java, Xvfb, xvfb-run, xauth, xwininfo and ImageMagick.
in_image() {
    [[ -n ${CIQ_IMAGE:-} && -z ${APPTAINER_CONTAINER:-} ]] || return 0
    need apptainer
    [[ -r $CIQ_IMAGE ]] || die "CIQ_IMAGE '$CIQ_IMAGE' is not a readable image."
    local binds=("$project_root" "$sdk" "$(readlink -f -- "$HOME/.Garmin")")
    [[ -n ${key:-} ]] && binds+=("$(dirname -- "$key")")
    exec apptainer exec --bind "$(IFS=,; printf '%s' "${binds[*]}")" "$CIQ_IMAGE" "$@"
}

simulator_windows() {
    xwininfo -root -tree 2>/dev/null |
        sed -n 's/^[[:space:]]*\(0x[0-9a-f]*\) "\(CIQ\|Connect IQ\)\( Device\)\? Simulator".*/\1/p'
}

under_display() {
    if [[ -z ${DISPLAY:-} ]]; then
        need xvfb-run
        need xauth
        exec xvfb-run -a -s '-screen 0 1280x1024x24' "$@"
    fi
}

stop_simulator() {
    if [[ -n ${load_pid:-} ]]; then
        kill "$load_pid" 2>/dev/null || true
        wait "$load_pid" 2>/dev/null || true
    fi
    if [[ -n ${sim_pid:-} ]]; then
        kill "$sim_pid" 2>/dev/null || true
        wait "$sim_pid" 2>/dev/null || true
    fi
}

start_simulator() {
    need timeout
    need xwininfo
    [[ -x $sdk/bin/simulator && -x $sdk/bin/monkeydo ]] ||
        die "These scripts need the Linux Connect IQ simulator and monkeydo."
    if [[ -n $(simulator_windows) ]]; then
        die "Close the existing Connect IQ simulator before starting this script."
    fi
    trap stop_simulator EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    "$sdk/bin/simulator" >"$sim_log" 2>&1 &
    sim_pid=$!
    for ((attempt = 0; attempt < 30; attempt++)); do
        if ! kill -0 "$sim_pid" 2>/dev/null; then
            die "Connect IQ simulator exited on startup. See $sim_log for dependency or display errors."
        fi
        local windows
        windows=$(simulator_windows)
        if [[ -n $windows ]]; then
            window_id=${windows##*$'\n'}
            return
        fi
        sleep 1
    done
    die "Connect IQ simulator window did not appear. See $sim_log."
}
