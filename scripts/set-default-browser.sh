#!/usr/bin/env bash
# Sets the Omarchy default browser (omarchy-launch-browser and the XDG
# http/https/html handlers) from data/browser.txt, installing it if missing.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

browser="$(grep -vE '^\s*(#|$)' data/browser.txt | head -1)"
current="$(omarchy-default-browser)"

echo "==> Setting default browser"

if [[ "$current" == "$browser" ]]; then
  echo "  - already set to $browser"
else
  omarchy-default-browser --install "$browser"
fi
