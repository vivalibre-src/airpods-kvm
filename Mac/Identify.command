#!/bin/zsh -f
set -eu
umask 077
dir="$HOME/Library/Application Support/AirPodsKVM"
[[ ! -L "$dir" ]] || { echo "Refusing a linked settings directory." >&2; exit 1; }
/bin/mkdir -p "$dir"
stage=$(/usr/bin/mktemp -d "$dir/.select.XXXXXXXX")
trap '/bin/rm -rf "$stage"' EXIT
/usr/sbin/system_profiler -json SPBluetoothDataType > "$stage/devices.json"
/usr/bin/osascript -l JavaScript - "$stage/devices.json" > "$stage/choices" <<'JS'
ObjC.import("Foundation")
function run(args) {
  const json = $.NSString.stringWithContentsOfFileEncodingError(args[0], $.NSUTF8StringEncoding, null)
  const devices = JSON.parse(ObjC.unwrap(json)).SPBluetoothDataType || []
  const found = {}
  for (const group of devices) {
    for (const key of ["device_connected", "device_not_connected"]) {
      for (const record of group[key] || []) {
        for (const name of Object.keys(record)) {
          const item = record[name]
          if (String(item.device_productID).toLowerCase() !== "0x2027") continue
          const addr = String(item.device_address).replace(/-/g, ":").toUpperCase()
          if (/^([0-9A-F]{2}:){5}[0-9A-F]{2}$/.test(addr)) {
            found[addr] = name.replace(/[\x00-\x1F\x7F-\x9F\u2028\u2029]/g, " ")
          }
        }
      }
    }
  }
  return Object.keys(found).sort().map(a => a + " " + found[a]).join("\n")
}
JS
typeset -a choices
while IFS= read -r row; do
  [[ -z "$row" ]] || choices+=("$row")
done < "$stage/choices"
if (( ! ${#choices} )); then
  echo "No paired AirPods Pro 3 found. Pair them in System Settings > Bluetooth and try again." >&2
  exit 1
fi
pick=1
if (( ${#choices} > 1 )); then
  for ((i=1; i<=${#choices}; i++)); do
    printf '%d. %s (ends in %s)\n' "$i" "${choices[i]:18}" "${choices[i]:12:5}"
  done
  printf 'Enter the pair number or press Return to cancel: '
  read -r pick
  [[ "$pick" == [1-9]* && "$pick" != *[^0-9]* && ${#pick} -le 5 ]] && (( pick <= ${#choices} )) || exit 1
fi
dest="$dir/.airpods-address"
[[ ! -L "$dest" && ! -d "$dest" ]] || exit 1
printf '%s' "${choices[pick]:0:17}" > "$stage/address"
/bin/mv -f "$stage/address" "$dest"
echo 'AirPods Pro 3 selection saved on this Mac.'
