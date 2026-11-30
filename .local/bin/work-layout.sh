#!/bin/sh
# Current 3-monitor work layout
# Left: DisplayPort-1 (2560x1440), Right: DisplayPort-2 (2560x1440)
# Bottom: eDP (primary) 2256x1504 scaled to 0.75
# Workspaces: 1 -> DisplayPort-1, 2 -> DisplayPort-2, 3 -> eDP
#
# 2026-10-13: xrandr display setup disabled - mode-set segfaults Xorg in
# amdgpu_drv (RRCrtcSet), same bug as the i3 config lines. Re-enable after fix.
# xrandr \
#   --output DisplayPort-1 --mode 2560x1440 --pos 0x0 --rotate normal \
#   --output DisplayPort-2 --mode 2560x1440 --pos 2560x0 --rotate normal \
#   --output eDP --primary --mode 2256x1504 --pos 1695x1440 --scale 0.75x0.75 --rotate normal \
#   --output DisplayPort-0 --off \
#   --output DisplayPort-3 --off \
#   --output DisplayPort-4 --off \
#   --output DisplayPort-5 --off \
#   --output DisplayPort-6 --off \
#   --output DisplayPort-7 --off

# Move workspaces onto their monitors
focused=$(i3-msg -t get_workspaces 2>/dev/null | jq -r '.[] | select(.focused) | .name' 2>/dev/null)

i3-msg '[workspace="^1$"] move workspace to output DisplayPort-1' >/dev/null 2>&1
i3-msg '[workspace="^2$"] move workspace to output DisplayPort-2' >/dev/null 2>&1
i3-msg '[workspace="^3$"] move workspace to output eDP' >/dev/null 2>&1

# Restore the previously focused workspace
[ -n "$focused" ] && i3-msg "workspace \"$focused\"" >/dev/null 2>&1

# Launch Proton VPN
pgrep -x protonvpn-app >/dev/null 2>&1 || protonvpn-app >/dev/null 2>&1 &

# Switch default audio output to the Logi USB Headset
sink=$(pactl list sinks | sed -n 's/.*Description: \(.*Logi USB Headset.*\)/\1/p' | head -1)
if [ -n "$sink" ]; then
  pactl set-default-sink "$sink" 2>/dev/null
  pactl set-sink-mute "$sink" 0 2>/dev/null
  killall -SIGUSR1 i3status 2>/dev/null
fi
