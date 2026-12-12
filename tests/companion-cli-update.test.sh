#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/photolog-cli-test.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
mkdir -p "$test_dir/bin" "$test_dir/Photolog.app/Contents/MacOS"
xcrun swiftc -swift-version 5 -D CLI_TESTING "$root/Shared/RemoteRuntimeState.swift" "$root/CLI/main.swift" -o "$test_dir/bin/photolog"
ln -s photolog "$test_dir/bin/photostory"
"$test_dir/bin/photostory" help | grep -q 'Usage: photostory'
"$test_dir/bin/photolog" help | grep -q 'Usage: photostory'
"$test_dir/bin/photostory" test-release-url https://github.com/cychong47/PhotoStory/releases/download/v1/Photolog.zip
"$test_dir/bin/photostory" test-release-url https://github.com/cychong47/folio/releases/download/v1/Photolog.zip
if "$test_dir/bin/photostory" test-release-url https://github.com/other/PhotoStory/releases/download/v1/Photolog.zip >/dev/null 2>&1; then
  echo 'untrusted release URL was accepted' >&2; exit 1
fi
xcrun swiftc -swift-version 5 -target arm64-apple-macos13.0 "$root/Shared/RemoteRuntimeState.swift" "$root/CLI/main.swift" -o "$test_dir/arm64"
xcrun swiftc -swift-version 5 -target x86_64-apple-macos13.0 "$root/Shared/RemoteRuntimeState.swift" "$root/CLI/main.swift" -o "$test_dir/x86_64"
lipo -create "$test_dir/arm64" "$test_dir/x86_64" -output "$test_dir/photolog"
ditto -c -k "$test_dir/photolog" "$test_dir/Photolog-CLI.zip"
mkdir "$test_dir/unpacked"
ditto -x -k "$test_dir/Photolog-CLI.zip" "$test_dir/unpacked"
cmp "$test_dir/photolog" "$test_dir/unpacked/photolog"
cp /usr/bin/true "$test_dir/Photolog.app/Contents/MacOS/Photolog"
cp /usr/bin/true "$test_dir/Photolog.app/Contents/MacOS/photostory"
ln -s photostory "$test_dir/Photolog.app/Contents/MacOS/photolog-cli"
cat > "$test_dir/Photolog.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.folio.app</string><key>CFBundleName</key><string>Photolog</string><key>CFBundleExecutable</key><string>Photolog</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>99.0</string></dict></plist>
PLIST
codesign --force --sign - "$test_dir/Photolog.app/Contents/MacOS/photostory" >/dev/null 2>&1
codesign --force --sign - "$test_dir/Photolog.app/Contents/MacOS/Photolog" >/dev/null 2>&1
codesign --force --sign - "$test_dir/Photolog.app" >/dev/null 2>&1
ditto -c -k --keepParent "$test_dir/Photolog.app" "$test_dir/valid.zip"
mkdir -p "$test_dir/installed"
ditto "$test_dir/Photolog.app" "$test_dir/installed/Photolog.app"
/usr/libexec/PlistBuddy -c 'Set :CFBundleShortVersionString 1.0' "$test_dir/installed/Photolog.app/Contents/Info.plist"
if PHOTOLOG_TEST_ARCHIVE="$test_dir/valid.zip" PHOTOLOG_TEST_INSTALLED_APP="$test_dir/installed/Photolog.app" PHOTOLOG_TEST_FAIL_INSTALL=1 "$test_dir/bin/photolog" update app >/dev/null 2>&1; then
  echo 'simulated app installation failure was accepted' >&2; exit 1
fi
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$test_dir/installed/Photolog.app/Contents/Info.plist")" = '1.0'
PHOTOLOG_TEST_ARCHIVE="$test_dir/valid.zip" PHOTOLOG_TEST_INSTALLED_APP="$test_dir/installed/Photolog.app" "$test_dir/bin/photolog" update app
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$test_dir/installed/Photolog.app/Contents/Info.plist")" = '99.0'
codesign --verify --deep --strict "$test_dir/installed/Photolog.app"
printf 'invalid' > "$test_dir/bad.zip"
cp "$test_dir/bin/photolog" "$test_dir/original"
if PHOTOLOG_TEST_ARCHIVE="$test_dir/bad.zip" "$test_dir/bin/photolog" update cli >/dev/null 2>&1; then
  echo 'invalid archive was accepted' >&2; exit 1
fi
cmp "$test_dir/bin/photolog" "$test_dir/original"
mkdir "$test_dir/standalone"
cp "$test_dir/original" "$test_dir/standalone/photolog"
PHOTOLOG_TEST_ARCHIVE="$test_dir/valid.zip" "$test_dir/standalone/photolog" update cli
test "$(readlink "$test_dir/standalone/photostory")" = 'photolog'
PHOTOLOG_TEST_ARCHIVE="$test_dir/valid.zip" "$test_dir/bin/photolog" update cli
cmp "$test_dir/bin/photolog" "$test_dir/Photolog.app/Contents/MacOS/photostory"
echo 'App rollback and update, CLI update, and invalid-archive preservation passed'
