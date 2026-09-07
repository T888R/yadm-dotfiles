#!/bin/bash

set -o pipefail

flameshot gui --raw | magick - -quality 85 "$HOME/Pictures/Screenshots/$(date +%s).jpg"
