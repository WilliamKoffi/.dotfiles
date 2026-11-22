#!/bin/bash

# Waybar audio badge and hardware volume control. PipeWire is masked whenever
# no screencast is running (see system:screencast.sh), so this prints one state
# at a time instead of letting waybar's wireplumber module go stale:
#   off   - pipewire down: muted speaker
#   muted - sink muted
#   on    - speaker icon + volume

sink="@DEFAULT_AUDIO_SINK@"
off_icon=$'\uf026'
low_icon=$'\uf027'
high_icon=$'\uf028'
bar_signal=8

audio_up() {
    systemctl --user is-active --quiet wireplumber.service
}

refresh_bar() {
    pkill -RTMIN+"$bar_signal" waybar 2>/dev/null || true
}

emit() { # class text tooltip
    printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$2" "$1" "$3"
}

toggle_audio() {
    if ! audio_up; then
        "$HOME/.local/bin/system:screencast.sh" on
        refresh_bar
        return
    fi

    wpctl set-mute "$sink" toggle
    refresh_bar
}

adjust_volume() { # up|down
    audio_up || return 0

    local step="5%+"
    if [[ "$1" == "down" ]]; then
        step="5%-"
    else
        wpctl set-mute "$sink" 0
    fi

    wpctl set-volume "$sink" "$step"
    refresh_bar
}

render_status() {
    if ! audio_up; then
        emit off "$off_icon off" "Audio disabled — screencast off. Click to enable."
        return
    fi

    local volume muted icon
    read -r volume muted <<<"$(wpctl get-volume "$sink" 2>/dev/null |
        awk '{printf "%d %s", $2 * 100, ($3 == "[MUTED]") ? "yes" : "no"}')"

    if [[ -z "$volume" ]]; then
        emit muted "$off_icon …" "Audio starting…"
        return
    fi

    if [[ "$muted" == "yes" ]]; then
        emit muted "$off_icon muted" "Muted — click to unmute"
        return
    fi

    icon="$high_icon"
    (( volume < 34 )) && icon="$low_icon"
    emit on "$icon $volume%" "Volume $volume% — click to mute, scroll to adjust"
}

case "${1:-}" in
    toggle) toggle_audio ;;
    up|down) adjust_volume "$1" ;;
    *) render_status ;;
esac
