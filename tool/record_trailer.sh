#!/bin/bash
# Records the self-playing demo from a booted simulator.
# Usage: tool/record_trailer.sh <simulator-udid> <output-dir>
set -euo pipefail
cd "$(dirname "$0")/.."
udid=$1 out=$2 app=com.quadrine.tamilwordsearch
mkdir -p "$out"

flutter build ios --simulator --debug -t tool/trailer_main.dart
# CocoaPods tidies the project file on every build; leave it as committed.
git checkout -q -- ios/Runner.xcodeproj/project.pbxproj
xcrun simctl terminate "$udid" $app 2>/dev/null || true
xcrun simctl install "$udid" build/ios/iphonesimulator/Runner.app
log="$(xcrun simctl get_app_container "$udid" $app data)/tmp/trailer.log"
rm -f "$log"

xcrun simctl io "$udid" recordVideo --codec h264 --mask ignored --force "$out/raw.mov" &
recorder=$!
sleep 2
xcrun simctl launch "$udid" $app
for _ in $(seq 90); do
  grep -q '^end' "$log" 2>/dev/null && break
  sleep 1
done
kill -INT $recorder
wait $recorder || true
cp "$log" "$out/events.log"
