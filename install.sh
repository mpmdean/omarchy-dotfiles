#!/usr/bin/env bash
# Personal Omarchy setup. Each script under scripts/ is a standalone,
# idempotent step - see README.md for what each one does.
#
# Usage: ./install.sh [step ...]   (default: all steps, in order)
#   e.g. ./install.sh install-vpn
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

all_steps=(remove-defaults install-webapps install-themes install-extras install-vesta install-conda-env set-default-editor set-default-browser set-dock-pins set-world-clock set-window-corners set-monitors set-printers set-dictation install-rclone-sync install-vpn)
steps=("$@")
[[ ${#steps[@]} -eq 0 ]] && steps=("${all_steps[@]}")

for step in "${steps[@]}"; do
  echo "==> $step"
  ./scripts/"$step".sh
done
