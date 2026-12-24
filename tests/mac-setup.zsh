#!/bin/zsh -f
# Isolated macOS test. No real device enumeration, startup or Bluetooth calls.
set -eu
src="${0:A:h:h}/Mac"
tmp=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/pods-test.XXXXXXXX")
trap '/bin/rm -rf "$tmp"' EXIT
export HOME="$tmp/fake home"
mkdir -p "$HOME" "$tmp/mac folder"
cd "$tmp/mac folder"
cp "$src"/*.command "$src"/connect.c .
for script in *.command; do /bin/zsh -n "$script"; done
cp /usr/bin/true blueutil
sed -i '' 's|^blue=/opt/homebrew/bin/blueutil|blue=./blueutil|' Build.command
sed -i '' 's|/usr/sbin/system_profiler -json SPBluetoothDataType|/bin/cat fixture.json|' Identify.command
runtime="$HOME/Library/Application Support/AirPodsKVM"
addr="$runtime/.airpods-address"
printf '%s' '{"SPBluetoothDataType":[]}' > fixture.json
if ./Identify.command; then exit 1; fi
first='{"A":{"device_productID":"0x2027","device_address":"11-22-33-44-55-66"}}'
second='{"B":{"device_productID":"0x2027","device_address":"11-22-33-44-55-77"}}'
printf '{"SPBluetoothDataType":[{"device_not_connected":[%s]}]}' "$first" > fixture.json
./Identify.command
[[ "$(<"$addr")" == "11:22:33:44:55:66" && "$(stat -f %Lp "$addr")" == 600 ]] || exit 1
printf '{"SPBluetoothDataType":[{"device_connected":[%s],"device_not_connected":[%s]}]}' "$first" "$second" > fixture.json
if echo 3 | ./Identify.command; then exit 1; fi
[[ "$(<"$addr")" == "11:22:33:44:55:66" ]] || exit 1
echo 2 | ./Identify.command
[[ "$(<"$addr")" == "11:22:33:44:55:77" ]] || exit 1
./Build.command
./Build.command verify
cp /usr/bin/false blueutil
if ./Build.command verify; then exit 1; fi
./Build.command
./Build.command verify
echo '// source change' >> connect.c
if ./Build.command verify; then exit 1; fi
./Build.command
./Build.command verify
echo broken >> "$runtime/Pods Connect.app/Contents/Info.plist"
if ./Build.command verify || ./Build.command; then exit 1; fi
./Login.command install
./Login.command install
./Login.command remove
file="$HOME/Library/LaunchAgents/local.kvm.pods-login.plist"
[[ ! -f "$file" ]] || exit 1
echo other > "$file"
if ./Login.command remove; then exit 1; fi
[[ "$(<"$file")" == other ]] || exit 1
echo 'PASS: selection, build, verification and login ownership'
