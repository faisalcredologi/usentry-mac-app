#!/bin/zsh
set -eu
cd "$(dirname "$0")"
swift build -c release
bundle=uSentry.app
app=$bundle/Contents
mkdir -p "$app/MacOS" "$app/Resources"
cp .build/release/uSentry "$app/MacOS/uSentry.new"
mv "$app/MacOS/uSentry.new" "$app/MacOS/uSentry"
cp Info.plist "$app/"
if [[ -f uSentry.icns ]]; then cp uSentry.icns "$app/Resources/"; fi
if [[ -d Fonts ]]; then mkdir -p "$app/Resources/Fonts"; cp Fonts/*.ttf "$app/Resources/Fonts/"; fi
# A stable certificate lets the Keychain remember "Always Allow" between builds.
identity=$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')
codesign -s "${identity:--}" --force "$bundle"
codesign --verify --strict "$bundle"
