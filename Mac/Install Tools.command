#!/bin/zsh -f
set -eu
cd "${0:A:h}"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
dir="$HOME/Library/Application Support/AirPodsKVM"
if /usr/bin/pgrep -x Hammerspoon >/dev/null; then
  echo 'A Hammerspoon session is running. Review README.md before installing.' >&2
  exit 1
fi
command -v brew >/dev/null || { echo "Install Homebrew from https://brew.sh/ first." >&2; exit 1; }
/usr/bin/xcode-select -p >/dev/null || { echo "Install Apple Command Line Tools first." >&2; exit 1; }
command -v blueutil >/dev/null || brew install blueutil
[[ -d /Applications/Hammerspoon.app ]] || brew install --cask hammerspoon
./Identify.command
./Build.command verify 2>/dev/null || ./Build.command
./Build.command verify
/usr/bin/open -n -g -W "$dir/Pods Connect.app" --args --is-connected "$(/bin/cat "$dir/.airpods-address")"
./"Start Test.command"
