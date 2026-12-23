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
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"
capture_runtime_log() {
    xcrun simctl spawn "$device" log show --last 2m --style compact \
        --predicate 'process == "LanguageIsland" OR eventMessage CONTAINS "com.languageisland.app"' \
        > "$evidence/runtime.log" 2>&1 || true
}
trap capture_runtime_log EXIT
launch=$(xcrun simctl launch --terminate-running-process "$device" "$bundle_id" 2>&1) || {
    printf '%s\n' "$launch" | tee "$evidence/launch.txt"
    exit 1
}
printf '%s\n' "$launch" | tee "$evidence/launch.txt"
pid=${launch##* }
[[ "$pid" =~ ^[0-9]+$ ]]
sleep 4
xcrun simctl io "$device" screenshot "$evidence/home.png"
kill -0 "$pid"
printf 'App remained running after launch and screenshot (PID %s).\n' "$pid" | tee -a "$evidence/launch.txt"


for page in words dialogue practice profile; do
    launch=$(xcrun simctl launch --terminate-running-process "$device" "$bundle_id" "--evidence-$page")
    printf '%s: %s\n' "$page" "$launch" | tee -a "$evidence/launch.txt"
    sleep 2
    xcrun simctl io "$device" screenshot "$evidence/$page.png"
    kill -0 "${launch##* }"
done
