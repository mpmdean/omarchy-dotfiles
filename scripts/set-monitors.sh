#!/usr/bin/env bash
# Installs the hyprmoncfg monitor profiles from data/monitors/ into
# ~/.config/hyprmoncfg/profiles/, then applies each one whose displays are
# all connected right now. Needs hyprmoncfg (see install-extras).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

dest="$HOME/.config/hyprmoncfg/profiles"

command -v hyprmoncfg >/dev/null || { echo "  - hyprmoncfg not installed; run install-extras first" >&2; exit 1; }
mkdir -p "$dest"

for json in data/monitors/*.json; do
  name="$(basename "$json" .json)"
  echo "==> Setting monitor profile '$name'"

  changed=0
  for src in data/monitors/"$name".*; do
    target="$dest/$(basename "$src")"
    if ! cmp -s "$src" "$target"; then
      cp "$src" "$target"
      changed=1
    fi
  done
  if ((changed)); then echo "  - installed to $dest"; else echo "  - already installed"; fi

  # Apply only inside a Hyprland session with every display in the profile
  # plugged in; otherwise hyprmoncfgd applies it when they are connected.
  if ! connected="$(hyprctl monitors -j 2>/dev/null | jq -r '.[].description')"; then
    echo "  - not in a Hyprland session; skipping apply"
    continue
  fi
  missing=0
  while IFS= read -r desc; do
    grep -qxF "$desc" <<<"$connected" || missing=1
  done < <(jq -r '.outputs[] | select(.enabled) | .description' "$json")
  if ((missing)); then
    echo "  - not all of its displays are connected; skipping apply"
  else
    # apply asks to keep the layout and reverts after 30s without a "y".
    echo y | hyprmoncfg apply "$name" >/dev/null
    echo "  - applied"
  fi
done
