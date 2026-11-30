#!/bin/bash

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

# Screen sharing (Meet, Chrome) rides on PipeWire. Audio is masked while the
# hardware is out for repair, so this brings up only what a screencast needs:
# pipewire + wireplumber, no pipewire-pulse.

units=(pipewire.socket pipewire.service pipewire-pulse.socket pipewire-pulse.service wireplumber.service)

on() {
    systemctl --user unmask "${units[@]}"
    systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service
    systemctl --user restart xdg-desktop-portal.service
    print_message success "screencast on — reload the Meet tab if the picker is missing"
}

off() {
    systemctl --user mask --now "${units[@]}"
    print_message success "screencast off"
}

status() {
    for unit in "${units[@]}"; do
        print_message info "$unit: $(systemctl --user is-active "$unit")"
    done
}

case "$1" in
    on|off|status) "$1" ;;
    *) print_message error "usage: ${0##*/} on|off|status"; exit 1 ;;
esac
