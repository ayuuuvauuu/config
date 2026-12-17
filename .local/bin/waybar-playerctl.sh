#!/usr/bin/env bash
# Print one JSON line for Waybar's custom/playerctl module.
# Selects a music player (native cmus/spotify or a browser tab on a music site),
# preferring one that is currently playing.

set -u

ALLOWED_URL='(music[.]youtube[.]com|open[.]spotify[.]com|soundcloud[.]com|bandcamp[.]com)'
ALLOWED_NAME='^(cmus|spotify)([.]|$)'

escape() {
    sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'
}

allowed() {
    local name="$1" url="$2"
    [[ "$name" =~ $ALLOWED_NAME ]] && return 0
    [[ "$url" =~ $ALLOWED_URL ]] && return 0
    return 1
}

playing=""
paused=""

while IFS= read -r player; do
    [[ -z "$player" ]] && continue

    name=$(playerctl --player="$player" metadata --format '{{playerName}}' 2>/dev/null) || continue
    url=$(playerctl --player="$player" metadata xesam:url 2>/dev/null)
    status=$(playerctl --player="$player" status 2>/dev/null) || continue

    allowed "$name" "$url" || continue

    if [[ "$status" == "Playing" ]]; then
        playing="$player"
        break
    elif [[ -z "$paused" ]]; then
        paused="$player"
    fi
done < <(playerctl --list-all 2>/dev/null)

target="${playing:-$paused}"

if [[ -z "$target" ]]; then
    printf '{"text":"","tooltip":"","alt":"","class":"stopped"}\n'
    exit 0
fi

title=$(playerctl --player="$target" metadata xesam:title 2>/dev/null | escape)
artist=$(playerctl --player="$target" metadata xesam:artist 2>/dev/null | escape)
status=$(playerctl --player="$target" status 2>/dev/null)

jq -nc \
    --arg title "$title" \
    --arg artist "$artist" \
    --arg status "$status" \
    '{
        text: (if $artist == "" then $title else ($title + " ~ " + $artist) end),
        tooltip: ($status + " : " + $title),
        alt: $status,
        class: ($status | ascii_downcase)
    }'
