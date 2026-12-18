#!/bin/sh
# Play the same audio on every connected Bluetooth headset at once.
#
# Creates a PipeWire "combine sink" (bt_shared) whose outputs are all
# currently connected Bluetooth sinks, makes it the default output and moves
# playing streams onto it. latency_compensate delays the faster headset so
# both stay in sync.
#
# Usage: bt-audio-share.sh on|off|toggle|status

SINK_NAME=bt_shared

module_ids() {
    pactl list short modules |
        awk -v n="sink_name=$SINK_NAME" '$2 == "module-combine-sink" && index($0, n) { print $1 }'
}

bt_sinks() {
    pactl list short sinks | awk '$2 ~ /^bluez_output\./ { print $2 }'
}

notify() {
    command -v notify-send >/dev/null && notify-send -a Bluetooth "Shared audio" "$1"
    echo "$1"
}

stop() {
    for id in $(module_ids); do pactl unload-module "$id"; done
}

start() {
    sinks=$(bt_sinks)
    count=$(printf '%s\n' "$sinks" | grep -c .)
    if [ "$count" -lt 2 ]; then
        notify "Need at least 2 connected Bluetooth headsets (found $count)."
        exit 1
    fi
    stop
    slaves=$(printf '%s\n' "$sinks" | paste -sd, -)
    pactl load-module module-combine-sink \
        sink_name="$SINK_NAME" \
        sink_properties=device.description=Shared-Bluetooth \
        slaves="$slaves" \
        latency_compensate=yes >/dev/null || { notify "Failed to create shared sink."; exit 1; }
    pactl set-default-sink "$SINK_NAME"
    for input in $(pactl list short sink-inputs | cut -f1); do
        pactl move-sink-input "$input" "$SINK_NAME" 2>/dev/null
    done
    notify "Playing on $count headsets."
}

case "$1" in
    on)     start ;;
    off)    stop; notify "Stopped sharing." ;;
    toggle) if [ -n "$(module_ids)" ]; then stop; notify "Stopped sharing."; else start; fi ;;
    status) [ -n "$(module_ids)" ] ;;
    *)      echo "usage: $0 on|off|toggle|status" >&2; exit 2 ;;
esac
