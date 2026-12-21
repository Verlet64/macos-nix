#!/bin/sh
# Builds and activates this flake's nix-darwin configuration. Needs a real
# terminal window (Terminal.app, iTerm, etc.) — sudo's password prompt can't
# reach it through Claude Code's tool calls or its "! command" passthrough,
# neither of which give you a real interactive terminal.
#
#   sh switch.sh
set -eu

cd "$(dirname "$0")"

profile_script=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
if [ -f "$profile_script" ]; then
  # shellcheck disable=SC1090
  . "$profile_script"
fi

if ! command -v nix >/dev/null 2>&1; then
  echo "switch: nix isn't on PATH. Run macos-devel/bootstrap.sh first." >&2
  exit 1
fi

if command -v darwin-rebuild >/dev/null 2>&1; then
  darwin-rebuild switch --flake "$(pwd)#Tawhids-MacBook-Pro" --impure
else
  echo "switch: darwin-rebuild isn't installed yet; activating for the first time..."
  nix run nix-darwin -- switch --flake "$(pwd)#Tawhids-MacBook-Pro" --impure
fi

echo "switch: done."
echo "switch: /run/current-system -> $(readlink /run/current-system)"
echo "switch: open a new terminal (or re-source nix-daemon.sh) to get darwin-rebuild on PATH here."
