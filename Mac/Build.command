#!/bin/zsh -f
set -eu
umask 077
cd "${0:A:h}"
base="$HOME/Library/Application Support/AirPodsKVM"
app="$base/Pods Connect.app"
receipt="$base/.build-receipt"

check_signed() {
  local tree="$1/Contents"
  [[ -d "$1" && ! -L "$1" && -x "$tree/MacOS/PodsConnect" ]] &&
    [[ -z "$(/usr/bin/find "$1" -type l -print -quit)" ]] &&
    [[ "$(/usr/bin/plutil -extract CFBundleIdentifier raw "$tree/Info.plist")" == local.kvm.PodsConnect ]] &&
    /usr/bin/codesign --verify --strict "$1"
}
fingerprint() {
  /usr/bin/shasum -a 256 < "$1/Contents/MacOS/PodsConnect"
  /usr/bin/shasum -a 256 < "$1/Contents/Info.plist"
}
blue=/opt/homebrew/bin/blueutil
[[ -x "$blue" ]] || blue=/usr/local/bin/blueutil
[[ -x "$blue" && -f "$blue" ]] || { echo "Missing blueutil. Run Install Tools.command." >&2; exit 1; }
recipe() {
  /usr/bin/shasum -a 256 connect.c Build.command "$blue"
}
owned() {
  [[ -f "$receipt" && ! -L "$receipt" ]] &&
    check_signed "$app" &&
    [[ "$(fingerprint "$app")" == "$(/usr/bin/head -n 2 "$receipt")" ]]
}
[[ ! -L "$base" && ! -L "$app" && ! -L "$receipt" && ! -d "$receipt" ]] || exit 1
if [[ "${1:-}" == verify ]]; then
  owned && [[ "$(recipe)" == "$(/usr/bin/tail -n 3 "$receipt")" ]] && exit 0
  echo "Missing, changed or outdated app. Check the runtime folder and run Build.command." >&2
  exit 1
fi
if [[ -e "$app" ]] && ! owned; then
  echo "Cannot verify the existing app. Move it aside for inspection before building." >&2
  exit 1
fi
/bin/mkdir -p "$base"
stage=$(/usr/bin/mktemp -d "$base/.build.XXXXXXXX")
trap '/bin/rm -rf "$stage"' EXIT
candidate="$stage/Pods Connect.app"
dir="$candidate/Contents"
/bin/mkdir -p "$dir/MacOS"
cat > "$dir/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>PodsConnect</string>
<key>CFBundleIdentifier</key><string>local.kvm.PodsConnect</string>
<key>CFBundleName</key><string>Pods Connect</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSBluetoothAlwaysUsageDescription</key><string>Connect your paired AirPods when you select this computer with the KVM or press Retry.</string>
<key>NSBluetoothPeripheralUsageDescription</key><string>Check and connect your paired AirPods.</string>
</dict></plist>
PLIST
/usr/bin/clang -O2 -Wall -Wextra -mmacosx-version-min=13.0 connect.c -o "$dir/MacOS/PodsConnect"
/usr/bin/codesign --force --sign - "$candidate"
check_signed "$candidate" || exit 1
{ fingerprint "$candidate"; recipe; } > "$stage/receipt"
if [[ -e "$app" ]]; then
  owned || exit 1
  /bin/mv "$app" "$stage/previous.app"
fi
if ! /bin/mv "$candidate" "$app"; then
  [[ ! -e "$stage/previous.app" ]] || /bin/mv "$stage/previous.app" "$app"
  exit 1
fi
/bin/mv "$stage/receipt" "$receipt"
echo "Built and verified Pods Connect."
