#!/bin/zsh
# 运行自动计时判定测试（只需 Command Line Tools）
set -e
cd "$(dirname "$0")/.."
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
: > "$TMP/empty.modulemap"
cat > "$TMP/vfs.yaml" << YAML
{ "version": 0, "case-sensitive": "false", "roots": [
  { "type": "file", "name": "/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap",
    "external-contents": "$TMP/empty.modulemap" } ] }
YAML
cp Tests/AutoStartTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/CountdownReadout.swift Sources/下班啦/PlayfulCopy.swift Sources/下班啦/WorkTimerModel.swift Sources/下班啦/LoginItemManager.swift Sources/下班啦/ActivityStore.swift Sources/下班啦/HappinessScore.swift -o "$TMP/t"
"$TMP/t"
cp Tests/ActivityStoreTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/ActivityStore.swift Sources/下班啦/ScreenTimeSupport.swift Sources/下班啦/HappinessScore.swift -o "$TMP/activity-tests"
"$TMP/activity-tests"
cp Tests/BubbleLayoutTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/PlayfulCopy.swift Sources/下班啦/BubbleController.swift -o "$TMP/bubble-layout-tests"
"$TMP/bubble-layout-tests"
cp Tests/HappinessScoreTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/HappinessScore.swift -o "$TMP/happiness-score-tests"
"$TMP/happiness-score-tests"
cp Tests/HappinessResultPresentationTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/HappinessScore.swift Sources/下班啦/PlayfulCopy.swift Sources/下班啦/HappinessJournal.swift -o "$TMP/happiness-result-presentation-tests"
"$TMP/happiness-result-presentation-tests"
cp Tests/NeutralGlassMaterialTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" -o "$TMP/neutral-glass-material-tests"
"$TMP/neutral-glass-material-tests"
cp Tests/ReminderSelectionTests.swift "$TMP/main.swift"
swiftc -target arm64-apple-macos13.0 -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" \
  "$TMP/main.swift" Sources/下班啦/WaterVesselView.swift Sources/下班啦/ReminderModel.swift Sources/下班啦/BubbleController.swift Sources/下班啦/PlayfulCopy.swift Sources/下班啦/WorkTimerModel.swift Sources/下班啦/LoginItemManager.swift Sources/下班啦/ActivityStore.swift Sources/下班啦/HappinessScore.swift -o "$TMP/reminder-selection-tests"
"$TMP/reminder-selection-tests"
cp Tests/PlayfulCopyTests.swift "$TMP/main.swift"
swiftc -vfsoverlay "$TMP/vfs.yaml" -Xcc -ivfsoverlay -Xcc "$TMP/vfs.yaml" "$TMP/main.swift" Sources/下班啦/PlayfulCopy.swift -o "$TMP/copy-tests"
"$TMP/copy-tests"
