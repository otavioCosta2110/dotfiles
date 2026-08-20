#!/usr/bin/env bash

player=$(playerctl -l 2>/dev/null | head -n1)

if [ -z "$player" ]; then
  echo '{"text": ""}'
  exit 0
fi

status=$(playerctl status 2>/dev/null)

if [ "$status" != "Playing" ]; then
  echo '{"text": ""}'
  exit 0
fi

title=$(playerctl metadata title 2>/dev/null)
artist=$(playerctl metadata artist 2>/dev/null)

echo "{\"text\": \"  $artist - $title\"}"

# function to get if player is playing
function is_playing() {
  playerctl status 2>/dev/null | grep -q "Playing"
  #!/usr/bin/env bash

for p in $(playerctl -l); do
  status=$(playerctl -p "$p" status 2>/dev/null)
  if [ "$status" = "Playing" ]; then
    echo "$status"
    exit 0
  fi
done

for p in $(playerctl -l); do
  status=$(playerctl -p "$p" status 2>/dev/null)
  if [ "$status" = "Paused" ]; then
    echo "$status"
    exit 0
  fi
done

echo "Stopped"
}
