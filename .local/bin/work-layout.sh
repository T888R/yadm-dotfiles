#!/bin/sh
# Current 3-monitor work layout
# Left: DisplayPort-2, Center/Bottom: eDP (primary), Right: DisplayPort-1
xrandr \
  --output DisplayPort-2 --mode 2560x1440 --pos 0x0 --rotate normal \
  --output DisplayPort-1 --mode 2560x1440 --pos 2560x0 --rotate normal \
  --output eDP --primary --mode 2256x1504 --pos 1896x1440 --scale 0.75x0.75 --rotate normal \
  --output DisplayPort-0 --off \
  --output DisplayPort-3 --off \
  --output DisplayPort-4 --off \
  --output DisplayPort-5 --off \
  --output DisplayPort-6 --off \
  --output DisplayPort-7 --off
