#!/usr/bin/env bash
# bluetooth-find — locate a BLE device by RSSI proximity.
#
# AirPods (and most earbuds) only advertise while out of the case, or in the
# case with the lid open and the back button held ~5s (pairing mode). If they
# are connected to a phone they stay silent to everyone else.
#
#   system:bluetooth-find.sh                       # hunt anything named "AirPods"
#   system:bluetooth-find.sh --name="Bose"         # any other name pattern
#   system:bluetooth-find.sh --mac=8A:9D:B4:6B:CD:3A
#   system:bluetooth-find.sh --once                # one reading, then exit
#
# Walk slowly: -40 dBm is touching it, -90 dBm is the edge of range.

set -uo pipefail

pattern="AirPods"
mac=""
once=0
scan_secs=3600

usage() {
    cat <<'EOF'
usage: system:bluetooth-find.sh [--name=PATTERN] [--mac=MAC] [--once] [--timeout=SECS]

  -n, --name=PATTERN   device name to look for (case-insensitive), default "AirPods"
  -m, --mac=MAC        pin a MAC instead of resolving by name
      --once           print a single reading and exit (for scripts)
      --timeout=SECS   how long to keep scanning, default 3600
  -h, --help           this text

Exit status: 0 found, 1 nothing found (only meaningful with --once).
EOF
}

die() {
    printf 'system:bluetooth-find.sh: %s\n' "$1" >&2
    printf "try --help\n" >&2
    exit 2
}

while (($#)); do
    case "$1" in
        -n | --name) pattern="${2:-}"; shift 2 || die "--name needs a value" ;;
        --name=*) pattern="${1#*=}"; shift ;;
        -m | --mac) mac="${2:-}"; shift 2 || die "--mac needs a value" ;;
        --mac=*) mac="${1#*=}"; shift ;;
        --once) once=1; shift ;;
        --timeout) scan_secs="${2:-}"; shift 2 || die "--timeout needs a value" ;;
        --timeout=*) scan_secs="${1#*=}"; shift ;;
        -h | --help) usage; exit 0 ;;
        *) die "unknown argument: $1" ;;
    esac
done

[[ -n $pattern || -n $mac ]] || die "need a --name or a --mac"
[[ $scan_secs =~ ^[0-9]+$ ]] || die "--timeout must be a number of seconds"

if [[ -z $mac && $once -eq 1 ]]; then
    # one-shot still needs a scan window long enough to hear an advert
    scan_secs=8
fi

bluetoothctl power on >/dev/null 2>&1 || true
bluetoothctl scan off >/dev/null 2>&1 || true
bluetoothctl --timeout "$scan_secs" scan on >/dev/null 2>&1 &
scan_pid=$!
trap 'kill "$scan_pid" 2>/dev/null; bluetoothctl scan off >/dev/null 2>&1; printf "\n"' EXIT

rssi_of() {
    bluetoothctl info "$1" 2>/dev/null |
        sed -n 's/.*RSSI: 0x[0-9a-f]* (\(-*[0-9]*\)).*/\1/p' | tail -1
}

# Strongest name-matching device that is advertising right now. Re-resolved
# every tick: AirPods rotate their random BLE address, so a pinned MAC goes
# stale mid-hunt. Stale cache entries have no RSSI and drop out here.
resolve() {
    local m r best="" best_r=-999
    while read -r m; do
        [[ -z $m ]] && continue
        r=$(rssi_of "$m")
        [[ -z $r ]] && continue
        if ((r > best_r)); then
            best_r=$r
            best=$m
        fi
    done < <(bluetoothctl devices 2>/dev/null | grep -i -- "$pattern" | awk '{print $2}')
    [[ -n $best ]] && printf '%s %s' "$best" "$best_r"
    return 0
}

bar() {
    local n=$((($1 + 100) / 6)) i out=""
    ((n < 0)) && n=0
    ((n > 10)) && n=10
    for ((i = 0; i < 10; i++)); do
        if ((i < n)); then out+="#"; else out+="."; fi
    done
    printf '%s' "$out"
}

hint() {
    case "$1" in
        -[0-5][0-9] | -60) echo "on top of it" ;;
        -6[1-9] | -7[0-5]) echo "same room" ;;
        -7[6-9] | -8[0-9]) echo "next room / behind something" ;;
        *) echo "far, or dropping out" ;;
    esac
}

report() {
    printf '  %s  %4s dBm  [%s]  %-28s\n' "$1" "$2" "$(bar "$2")" "$(hint "$2")"
}

if ((!once)); then
    printf 'Looking for "%s" — walk slowly, watch the bar.\n' "${pattern:-$mac}"
    printf 'Nothing showing? Take them out of the case, or lid open + hold the\n'
    printf 'back button ~5s until the light flashes white (pairing mode).\n\n'
fi

while :; do
    if [[ -z $mac ]]; then
        read -r found found_r <<<"$(resolve)"
        if [[ -z ${found:-} ]]; then
            if ((once)); then
                printf 'no device matching "%s" is advertising right now\n' "$pattern" >&2
                exit 1
            fi
            printf '\r  scanning… (nothing matching "%s" yet)          ' "$pattern"
            sleep 2
            continue
        fi
        mac=$found
        if ((!once)); then
            printf '\r%*s\r' 60 ''
            printf '  found %s (%s)\n\n' "$pattern" "$mac"
        fi
    fi

    rssi=$(rssi_of "$mac")
    if [[ -z $rssi ]]; then
        if ((once)); then
            printf 'no signal from %s right now\n' "$mac" >&2
            exit 1
        fi
        printf '\r  %s  no signal right now — keep walking       ' "$mac"
        sleep 1
        continue
    fi

    if ((once)); then
        report "$mac" "$rssi"
        exit 0
    fi

    printf '\r  %s  %4s dBm  [%s]  %-28s' "$mac" "$rssi" "$(bar "$rssi")" "$(hint "$rssi")"
    sleep 1
done
