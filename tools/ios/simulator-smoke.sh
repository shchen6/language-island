#!/usr/bin/env bash
set -euo pipefail
app=${1:?Pass the built simulator app}
evidence=${2:?Pass the artifact directory}
mkdir -p "$evidence"
bundle_id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
[[ "$bundle_id" == com.languageisland.app ]]
xcrun simctl list devices available -j > "$evidence/devices.json"
device=$(python3 - "$evidence/devices.json" <<'PY'
import json
import sys

with open(sys.argv[1]) as source:
    runtimes = json.load(source)["devices"]
for runtime, devices in sorted(runtimes.items(), reverse=True):
    if ".iOS-" not in runtime:
        continue
    for device in devices:
        if device["isAvailable"] and device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit("No available iPhone simulator")
PY
)
xcrun simctl status_bar "$device" clear 2>/dev/null || true
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"
launch=$(xcrun simctl launch "$device" "$bundle_id")
printf '%s\n' "$launch" | tee "$evidence/launch.txt"
pid=${launch##* }
[[ "$pid" =~ ^[0-9]+$ ]]
sleep 4
xcrun simctl io "$device" screenshot "$evidence/home.png"
kill -0 "$pid"
printf 'App remained running after launch and screenshot (PID %s).\n' "$pid" | tee -a "$evidence/launch.txt"
