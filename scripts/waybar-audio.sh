#!/bin/bash

# Waybar audio badge. PipeWire is masked whenever no screencast is running
# (see system:screencast.sh), and waybar's wireplumber module either drops out
# or keeps showing the last volume it saw. This prints one state at a time so
# the bar can say "disabled" instead of lying:
#   off   - pipewire down: muted speaker
#   muted - sink muted
#   on    - speaker icon + volume

sink="@DEFAULT_AUDIO_SINK@"
off_icon=$'\uf026'
low_icon=$'\uf027'
high_icon=$'\uf028'

audio_up() {
    systemctl --user is-active --quiet wireplumber.service
}

emit() { # class text tooltip
    printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$2" "$1" "$3"
}

case "$1" in
    toggle)
        if audio_up; then
            wpctl set-mute "$sink" toggle
        else
            "$HOME/.local/bin/system:screencast.sh" on
        fi
        exit
        ;;
    up|down)
        audio_up || exit 0
        step="5%+"
        [[ "$1" == "down" ]] && step="5%-"
        wpctl set-volume "$sink" "$step"
        exit
        ;;
esac

if ! audio_up; then
    emit off "$off_icon off" "Audio disabled — screencast off. Click to enable."
    exit
fi

read -r volume muted <<<"$(wpctl get-volume "$sink" 2>/dev/null |
    awk '{printf "%d %s", $2 * 100, ($3 == "[MUTED]") ? "yes" : "no"}')"

if [[ -z "$volume" ]]; then
    emit muted "$off_icon …" "Audio starting…"
elif [[ "$muted" == "yes" ]]; then
    emit muted "$off_icon muted" "Muted — click to unmute"
else
    icon="$high_icon"
    (( volume < 34 )) && icon="$low_icon"
    emit on "$icon $volume%" "Volume $volume% — click to mute, scroll to adjust"
fi
