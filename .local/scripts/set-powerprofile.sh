#!/usr/bin/env bash

# Check if AC adapter is connected (1 = plugged in, 0 = unplugged)
if cat /sys/class/power_supply/AC*/online | grep -q '1'; then
    powerprofilesctl set performance
else
    powerprofilesctl set balanced
fi
