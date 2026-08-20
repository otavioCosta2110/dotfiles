#!/bin/bash

if [[ -n "$NIRI_SOCKET" ]]; then
    if niri msg outputs | grep -A1 '(eDP-1)' | grep -q 'Disabled'; then
        niri msg output eDP-1 on
    else
        niri msg output eDP-1 off
    fi

elif [[ -n "$SWAYSOCK" ]]; then
  if swaymsg -t get_tree | grep -q "eDP-1"; then
    swaymsg output eDP-1 disable
  else
    swaymsg output eDP-1 enable
  fi
fi
