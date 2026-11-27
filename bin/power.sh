#!/bin/bash

device=$(upower -e | grep -m1 'battery\|line_power')
info=$(upower -i "$device" 2>/dev/null)

state=$(echo "$info" | awk '/state:/{print $2}')
percent=$(echo "$info" | awk '/percentage:/{print $2}')

if [[ "$state" == "charging" ]]; then
    echo "󰂄 $percent"
    exit 0
fi

if [[ "$state" == "fully-charged" ]]; then
    echo "󰁹 $percent"
    exit 0
fi

if [[ -n "$percent" ]]; then
    echo "󰁺 $percent"
    exit 0
fi

echo "󰚥 AC"
