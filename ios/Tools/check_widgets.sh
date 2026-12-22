#!/bin/sh
# Checks the iOS widgets on a Mac, with no simulator.
#   ios/Tools/check_widgets.sh                      compare with the app
#   ios/Tools/check_widgets.sh out.png samples.json and draw every size
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mktemp -d)
xcrun swiftc -swift-version 5 -target "$(uname -m)-apple-macos15" -o "$out/check" \
  "$root/ios/Tools/main.swift" "$root/ios/WeathurWidgets/WidgetForecast.swift" \
  "$root/ios/WeathurWidgets/WidgetFace.swift" "$root/ios/WeathurWidgets/WidgetStore.swift"
"$out/check" "$root" "$@"
