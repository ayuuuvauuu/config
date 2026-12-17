#!/usr/bin/env bash
# Media control for the same player Waybar's custom/playerctl module picks.

set -u

ACTION="${1:-}"

case "$ACTION" in
    next|previous|play-pause|play|pause|stop) ;;
    *) exit 1 ;;
esac

ALLOWED_URL='(open[.]spotify[.]com|spotify[.]com|music[.]youtube[.]com|soundcloud[.]com|bandcamp[.]com)'
ALLOWED_NAME='^(cmus|spotify)([.]|$)'

playing=""
fallback=""

while IFS= read -r player; do
    [[ -z "$player" ]] && continue

    name=$(playerctl --player="$player" metadata --format '{{playerName}}' 2>/dev/null) || continue
    url=$(playerctl --player="$player" metadata xesam:url 2>/dev/null)
    status=$(playerctl --player="$player" status 2>/dev/null) || continue

    allowed=0
    [[ "$name" =~ $ALLOWED_NAME ]] && allowed=1
    [[ "$url" =~ $ALLOWED_URL ]] && allowed=1
    (( allowed )) || continue

    if [[ "$status" == "Playing" ]]; then
        playing="$player"
        break
    fi

    [[ -z "$fallback" ]] && fallback="$player"
done < <(playerctl --list-all 2>/dev/null)

target="${playing:-$fallback}"
[[ -z "$target" ]] && exit 0

playerctl --player="$target" "$ACTION" 2>/dev/null
