#!/usr/bin/env bash
# Installs the extra tools listed in data/extras.txt: a pacman package and,
# where applicable, its matching Omarchy shell plugin and a systemd --user
# service to enable.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

DATA_FILE="data/extras.txt"

echo "==> Installing extras"
echo "    Note: Omarchy plugins run as unsandboxed code inside omarchy-shell."
echo "    Only entries you've reviewed and trust belong in data/extras.txt."

failed=()

while IFS='|' read -r -u3 name pkg plugin_url plugin_id service desc; do
  [[ -z "$name" || "$name" == \#* ]] && continue

  echo "  - $name: $desc"

  if [[ -n "$pkg" ]]; then
    # The package field may list several space-separated packages.
    read -ra pkgs <<<"$pkg"
    missing=()
    for p in "${pkgs[@]}"; do
      pacman -Qq "$p" &>/dev/null || missing+=("$p")
    done
    if ((${#missing[@]} == 0)); then
      echo "    package(s) '$pkg' already installed"
    else
      # Don't let one broken package (e.g. an AUR dependency that vanished)
      # stop every entry after it; report failures at the end instead.
      if ! yay -S --needed "${missing[@]}"; then
        echo "    !! failed to install: ${missing[*]}" >&2
        failed+=("$name")
        continue
      fi
    fi
  fi

  if [[ -n "$plugin_url" ]]; then
    if omarchy-plugin-list --json 2>/dev/null | jq -e --arg id "$plugin_id" 'any(.[]; .id == $id)' >/dev/null; then
      echo "    plugin '$plugin_id' already added"
    else
      omarchy-plugin-add "$plugin_url" --enable
    fi
  fi

  if [[ -n "$service" ]]; then
    if systemctl --user is-enabled --quiet "$service" && systemctl --user is-active --quiet "$service"; then
      echo "    service '$service' already enabled and running"
    else
      systemctl --user enable --now "$service"
    fi
  fi
done 3<"$DATA_FILE"

# Register the Git LFS filters in ~/.gitconfig (no repo hooks). Idempotent.
if command -v git-lfs &>/dev/null; then
  echo "  - git-lfs: registering global filters (git lfs install --skip-repo)"
  git lfs install --skip-repo
fi

# Piper text-to-speech, from upstream's PyPI release via uv (the AUR
# piper-tts package depends on python-pathvalidate, which no longer exists
# in the AUR or the repos). Installs the `piper` command into ~/.local/bin.
if command -v uv &>/dev/null; then
  if uv tool list 2>/dev/null | grep -q '^piper-tts '; then
    echo "  - piper-tts: already installed (uv tool)"
  else
    echo "  - piper-tts: installing with uv tool install"
    uv tool install piper-tts || failed+=("piper-tts")
  fi
else
  echo "  - piper-tts: skipped, uv not found" >&2
  failed+=("piper-tts")
fi

if ((${#failed[@]})); then
  echo "==> Extras that failed: ${failed[*]}" >&2
  exit 1
fi
