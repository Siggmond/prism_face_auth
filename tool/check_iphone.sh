#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../example"
app=dev.siggmond.nawaAuthDemo
if [[ "$1" == boot ]]; then
device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
phones = [(int(runtime.split("iOS-")[1].split("-")[0]), d["name"], d["udid"])
          for runtime, devices in json.load(sys.stdin)["devices"].items()
          if "iOS-" in runtime for d in devices
          if d["name"].startswith("iPhone") and "SE" not in d["name"]]
print(max(phones, key=lambda p: (p[0]==18, p[0], p[1]))[2])')
echo "iPhone simulator: $device"
echo "PRISM_DEVICE=$device" >> "$GITHUB_ENV"
xcrun simctl boot "$device" || xcrun simctl list devices | grep "$device.*Booted"
exit 0
fi
device="$PRISM_DEVICE"
set -x
if [[ "$1" == install ]]; then
xcrun simctl list devices booted
xcrun simctl install "$device" build/ios/iphonesimulator/Runner.app
applesimutils --byId "$device" --bundle "$app" --setPermissions faceid=YES
sleep 5
exit 0
fi
logs=$(mktemp -d)
trap 'xcrun simctl terminate "$device" "$app" 2>/dev/null || true' EXIT
wait_for() {
  set +x
  for ((i=0; i<42; i++)); do
    if grep -Fq "$1" "$log"; then return 0; fi
    if grep -q 'EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK' "$log"; then break; fi
    sleep 1
  done
  echo "Missing $1"
  tail -70 "$log"
  exit 1
}
for scenario in "$@"; do
  log="$logs/$scenario.log"
  enrolled=YES
  if [[ "$scenario" == unenrolled ]]; then enrolled=NO; fi
  applesimutils --byId "$device" --biometricEnrollment "$enrolled"
  sleep 2
  SIMCTL_CHILD_PRISM_CASE="$scenario" xcrun simctl launch --console "$device" "$app" >"$log" 2>&1 &
  launcher=$!
  wait_for "PRISM_TAPPED $scenario"
  if [[ "$scenario" != unenrolled ]]; then
    sleep 2
    if [[ "$scenario" == match ]]; then
      applesimutils --byId "$device" --biometricMatch
    else
      applesimutils --byId "$device" --biometricNonmatch
    fi
  fi
  wait_for "PRISM_PASS $scenario"
  grep 'PRISM_' "$log" | head -8
  xcrun simctl terminate "$device" "$app"
  kill "$launcher" 2>/dev/null || true
done
