#!/usr/bin/env bash
# Adds the printers in data/printers.txt to CUPS as driverless IPP
# Everywhere queues and sets their default options. Needs sudo; printers
# already set up with the same address and options are left alone.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

command -v lpadmin >/dev/null || { echo "  - CUPS not installed (pacman -S cups)" >&2; exit 1; }
if ! systemctl is-active --quiet cups.service cups.socket; then
  echo "==> Enabling CUPS"
  sudo systemctl enable --now cups.service
fi

# True if every key=value option is already the printer's default. PPD
# options (Duplex, PageSize) show as "*value" in lpoptions -l; IPP ones
# (sides-default shows as sides) in plain lpoptions.
options_set() {
  local name="$1" opt key val
  shift
  for opt in "$@"; do
    key="${opt%%=*}" val="${opt#*=}"
    lpoptions -p "$name" -l 2>/dev/null | grep -qE "^$key/.*\*$val( |$)" && continue
    lpoptions -p "$name" 2>/dev/null | tr ' ' '\n' | grep -qxF "${key%-default}=$val" && continue
    return 1
  done
}

default=""
while IFS='|' read -r name uri desc location options; do
  [[ -z "$name" || "$name" == \#* ]] && continue
  [[ -z "$default" ]] && default="$name"
  read -ra opts <<<"$options"
  echo "==> Setting printer '$name'"

  current_uri="$(lpstat -v "$name" 2>/dev/null | sed -n 's/^device for [^:]*: //p')"
  if [[ "$current_uri" == "$uri" ]] && options_set "$name" "${opts[@]}"; then
    echo "  - already set up ($uri)"
    continue
  fi

  # IPP Everywhere builds the queue from the printer's own description,
  # so the printer has to answer now (on-site or on the VPN).
  if ! timeout 10 ipptool -q "$uri" get-printer-attributes.test 2>/dev/null; then
    echo "  - can't reach $uri; skipping (re-run when on its network)" >&2
    continue
  fi

  args=(-p "$name" -E -v "$uri" -m everywhere -D "$desc" -L "$location")
  for opt in "${opts[@]}"; do args+=(-o "$opt"); done
  sudo lpadmin "${args[@]}"
  echo "  - added ($uri${options:+, $options})"
done < data/printers.txt

if [[ -n "$default" ]] && lpstat -v "$default" >/dev/null 2>&1 &&
  [[ "$(lpstat -d 2>/dev/null)" != *": $default" ]]; then
  sudo lpadmin -d "$default"
  echo "  - '$default' is the default printer"
fi
