#!/usr/bin/env bash
# bluetooth:hunt — locate a BLE device by RSSI proximity.
#
# AirPods (and most earbuds) only advertise while out of the case, or in the
# case with the lid open and the back button held ~5s (pairing mode). If they
# are connected to a phone they stay silent to everyone else.
#
#   bluetooth:hunt.sh                       # hunt anything named "AirPods"
#   bluetooth:hunt.sh --name="Bose"         # any other name pattern
#   bluetooth:hunt.sh --mac=8A:9D:B4:6B:CD:3A
#   bluetooth:hunt.sh --once                # one reading, then exit
#
# Walk slowly: -40 dBm is touching it, -90 dBm is the edge of range.

set -uo pipefail
source "$(dirname "$(readlink -f "$0")")/library:log.sh"
[[ -t 1 ]] || SUCCESS='' INFO='' WARNING='' ERROR='' NC=''

pattern="AirPods"
mac=""
once=0
scan_secs=3600

usage() {
    cat <<'EOF'
usage: bluetooth:hunt.sh [--name=PATTERN] [--mac=MAC] [--once] [--timeout=SECS]

  -n, --name=PATTERN   device name to look for (case-insensitive), default "AirPods"
  -m, --mac=MAC        pin a MAC instead of resolving by name
      --once           print a single reading and exit (for scripts)
      --timeout=SECS   how long to keep scanning, default 3600
  -h, --help           this text

Exit status: 0 found, 1 nothing found (only meaningful with --once).
EOF
}

die() {
    print_message error "bluetooth:hunt.sh: $1"
    print_message info "try --help" >&2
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

# Signal colour, same bands as hint
tone() {
    case "$1" in
        -[0-5][0-9] | -60) printf '%b' "$SUCCESS" ;;
        -6[1-9] | -7[0-5]) printf '%b' "$INFO" ;;
        -7[6-9] | -8[0-9]) printf '%b' "$WARNING" ;;
        *) printf '%b' "$ERROR" ;;
    esac
}

meter() {
    printf '%s  %s%4s dBm  [%s]  %-28s%b' "$1" "$(tone "$2")" "$2" "$(bar "$2")" "$(hint "$2")" "$NC"
}

report() {
    printf '  %s\n' "$(meter "$1" "$2")"
}

if ((!once)); then
    print_message info "Looking for \"${pattern:-$mac}\" — walk slowly, watch the bar."
    print_message info "Nothing showing? Take them out of the case, or lid open + hold the"
    print_message info "back button ~5s until the light flashes white (pairing mode)."
    echo
fi

while :; do
    if [[ -z $mac ]]; then
        read -r found found_r <<<"$(resolve)"
        if [[ -z ${found:-} ]]; then
            if ((once)); then
                print_message error "no device matching \"$pattern\" is advertising right now"
                exit 1
            fi
            printf '\r  %bscanning… (nothing matching "%s" yet)%b          ' "$WARNING" "$pattern" "$NC"
            sleep 2
            continue
        fi
        mac=$found
        if ((!once)); then
            printf '\r%*s\r' 60 ''
            print_message success "found $pattern ($mac)"
            echo
        fi
    fi

    rssi=$(rssi_of "$mac")
    if [[ -z $rssi ]]; then
        if ((once)); then
            print_message error "no signal from $mac right now"
            exit 1
        fi
        printf '\r  %s  %bno signal right now — keep walking%b       ' "$mac" "$WARNING" "$NC"
        sleep 1
        continue
    fi

    if ((once)); then
        report "$mac" "$rssi"
        exit 0
    fi

    printf '\r  %s' "$(meter "$mac" "$rssi")"
    sleep 1
done
