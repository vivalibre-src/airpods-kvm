#!/bin/zsh -f
set -eu
cd "${0:A:h}"
if /usr/bin/pgrep -x Hammerspoon >/dev/null; then
  echo 'Hammerspoon is already running. Use the Pods menu or quit before a standalone trial.' >&2
  exit 1
fi
if [[ ! -x /opt/homebrew/bin/blueutil && ! -x /usr/local/bin/blueutil ]]; then
  echo "Run Install Tools.command first." >&2
  exit 1
fi
./Build.command verify
[[ -s "$HOME/Library/Application Support/AirPodsKVM/.airpods-address" ]] || ./Identify.command
/usr/bin/open -g -a /Applications/Hammerspoon.app --args -MJConfigFile "$PWD/init.lua"
