#!/bin/bash

# Screen sharing (Meet, Chrome) rides on PipeWire. Audio is masked while the
# hardware is out for repair, so this brings up only what a screencast needs:
# pipewire + wireplumber, no pipewire-pulse.

units=(pipewire.socket pipewire.service pipewire-pulse.socket pipewire-pulse.service wireplumber.service)

on() {
    systemctl --user unmask "${units[@]}"
    systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service
    systemctl --user restart xdg-desktop-portal.service
    echo "screencast on — reload the Meet tab if the picker is missing"
}

off() {
    systemctl --user mask --now "${units[@]}"
    echo "screencast off"
}

status() {
    for unit in "${units[@]}"; do
        echo "- $unit: $(systemctl --user is-active "$unit")"
    done
}

case "$1" in
    on|off|status) "$1" ;;
    *) echo "usage: ${0##*/} on|off|status" >&2; exit 1 ;;
esac
