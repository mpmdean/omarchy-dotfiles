#!/usr/bin/env bash
# Sets the apps pinned to the Omarchy dock, in order, from
# data/dock-pinned.txt (`omarchy dock pinned <id>...`).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

mapfile -t pins < <(grep -vE '^\s*(#|$)' data/dock-pinned.txt | sed 's/[[:space:]]*$//')
(( ${#pins[@]} > 0 )) || { echo "No pins in data/dock-pinned.txt" >&2; exit 1; }

echo "==> Setting dock pins"

# Pinning an app that has no launcher yet isn't an error: the dock shows it
# once the app is installed. Warn so a typo doesn't go unnoticed.
for id in "${pins[@]}"; do
  found=
  IFS=: read -ra dirs <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for dir in "${dirs[@]}"; do
    [[ -f $dir/applications/$id.desktop ]] && { found=1; break; }
  done
  [[ -n $found ]] || echo "  - warning: no $id.desktop launcher found (not installed yet?)"
done

mapfile -t current < <(omarchy dock pinned)
if [[ "${current[*]}" == "${pins[*]}" ]]; then
  echo "  - already set"
else
  omarchy dock pinned "${pins[@]}"
  echo "  - pinned: ${pins[*]}"
fi
