#!/bin/zsh
# Runs Career Pilot on every installed iPhone and iPad simulator and checks it starts and keeps
# running, in light mode, dark mode and the largest text size. Saves a screenshot of each.
#   npm run devices:check                 every iPhone and iPad simulator
#   npm run devices:check -- "iPhone"     only devices whose name contains "iPhone"
# Screenshots go to ios/scripts/device_screenshots/ (not committed). Needs Xcode.
# Older iOS versions: install them in Xcode → Settings → Components, and they're included.

set -u
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
cd "$(dirname "$0")/../.."
FILTER="${1:-}"
OUT="ios/scripts/device_screenshots"
DD="$(mktemp -d)/dd"
mkdir -p "$OUT"

echo "Building for the simulator…"
if ! xcodebuild -project ios/CareerPilot.xcodeproj -scheme CareerPilot -destination 'generic/platform=iOS Simulator' \
     -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO build -quiet >"$OUT/build.log" 2>&1; then
  echo "✗ Build failed. See $OUT/build.log"; exit 1
fi
APP="$(ls -d "$DD"/Build/Products/Debug-iphonesimulator/*.app | head -1)"
BUNDLE="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
echo "Built $BUNDLE"

# "Name|UDID|iOS version|state" for each available iPhone/iPad.
LIST_PY="$(mktemp)"
cat >"$LIST_PY" <<'PY'
import json, sys
for runtime, devs in json.load(sys.stdin)["devices"].items():
    if ".iOS-" not in runtime:
        continue
    version = runtime.split(".iOS-")[1].split("-iPhone")[0].replace("-", ".")
    for d in devs:
        if d["name"].startswith(("iPhone", "iPad")):
            print("|".join([d["name"], d["udid"], version, d["state"]]))
PY
devices=("${(@f)$(xcrun simctl list devices available -j | python3 "$LIST_PY")}")
if [[ -z "${devices[*]}" ]]; then echo "✗ No iPhone or iPad simulators found. Add some in Xcode → Window → Devices and Simulators."; exit 1; fi

pass=0; fail=0; results=()
for row in "${devices[@]}"; do
  [[ -z "$row" ]] && continue
  IFS='|' read -r name udid version state <<<"$row"
  [[ -n "$FILTER" && "$name" != *"$FILTER"* ]] && continue
  booted_here=0
  if [[ "$state" != "Booted" ]]; then
    xcrun simctl boot "$udid" >/dev/null 2>&1 && booted_here=1
    xcrun simctl bootstatus "$udid" >/dev/null 2>&1
  fi
  xcrun simctl install "$udid" "$APP" >/dev/null 2>&1
  ok=1; notes=""
  for mode in "light|large" "dark|large" "light|accessibility-extra-extra-extra-large"; do
    IFS='|' read -r look size <<<"$mode"
    xcrun simctl ui "$udid" appearance "$look" >/dev/null 2>&1
    xcrun simctl ui "$udid" content_size "$size" >/dev/null 2>&1
    xcrun simctl terminate "$udid" "$BUNDLE" >/dev/null 2>&1
    pid="$(xcrun simctl launch "$udid" "$BUNDLE" 2>/dev/null | awk '{print $NF}')"
    sleep 6
    if [[ -z "$pid" ]] || ! kill -0 "$pid" 2>/dev/null; then
      ok=0; notes+=" crashed($look,$size)"
    fi
    shot="$OUT/${name// /_}-iOS$version-$look-${size%%-*}.png"
    xcrun simctl io "$udid" screenshot "$shot" >/dev/null 2>&1
  done
  # Put the device back the way it was.
  xcrun simctl ui "$udid" appearance light >/dev/null 2>&1
  xcrun simctl ui "$udid" content_size large >/dev/null 2>&1
  xcrun simctl terminate "$udid" "$BUNDLE" >/dev/null 2>&1
  (( booted_here )) && xcrun simctl shutdown "$udid" >/dev/null 2>&1
  if (( ok )); then pass=$((pass+1)); results+=("✓ $name (iOS $version)")
  else fail=$((fail+1)); results+=("✗ $name (iOS $version):$notes"); fi
  echo "${results[-1]}"
done

echo "\n$pass passed, $fail failed. Screenshots: $OUT"
(( fail == 0 ))
