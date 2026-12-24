#!/bin/zsh -f
set -eu
umask 077
cd "${0:A:h}"
dir="$HOME/Library/LaunchAgents"
label=local.kvm.pods-login
file="$dir/$label.plist"
[[ ! -L "$dir" && ! -L "$file" ]] || { echo "Refusing linked login files." >&2; exit 1; }
/bin/mkdir -p "$dir"
candidate=$(/usr/bin/mktemp "$dir/.pods-login.XXXXXXXX")
trap '/bin/rm -f "$candidate"' EXIT
/usr/bin/plutil -create xml1 "$candidate"
/usr/bin/plutil -insert Label -string "$label" "$candidate"
/usr/bin/plutil -insert RunAtLoad -bool YES "$candidate"
/usr/bin/plutil -insert ProgramArguments -array "$candidate"
for arg in /usr/bin/open -g -a /Applications/Hammerspoon.app --args -MJConfigFile "$PWD/init.lua"; do
  /usr/bin/plutil -insert ProgramArguments -string "$arg" -append "$candidate"
done
/usr/bin/plutil -lint "$candidate" >/dev/null
if [[ -e "$file" ]] && ! /usr/bin/cmp -s "$candidate" "$file"; then
  echo "Different launcher at $file. Leave it in place and inspect it before continuing." >&2
  exit 1
fi
case "${1:-install}" in
  install)
    [[ -e "$file" ]] || /bin/ln "$candidate" "$file"
    echo "AirPods KVM will launch at next login."
    ;;
  remove)
    /bin/rm -f "$file"
    echo "Removed login launcher. Quit the running helper separately."
    ;;
  *) echo "Usage: ./Login.command [install|remove]" >&2; exit 1 ;;
esac
