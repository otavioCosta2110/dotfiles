#!/bin/bash

workspaces=$(niri msg -j workspaces)
windows=$(niri msg -j windows)

echo "$workspaces" |
jq -r --argjson windows "$windows" '
  .[]
  | . as $ws
  | (
      $windows
      | map(select(.workspace_id == $ws.id))
      | length
    ) as $count
  | select($count > 0)
  | "\(.name):\($count)"
' |
paste -sd " " -
