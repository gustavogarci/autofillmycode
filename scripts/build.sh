#!/bin/zsh
# Builds build/AutoFillMyCode.app for Apple silicon and Intel. Downloads nothing.
# Set SIGNING_IDENTITY to choose a certificate; otherwise the best one available is used.
set -euo pipefail
cd "${0:A:h}/.."

version=$(<VERSION)
identity="${SIGNING_IDENTITY:-}"
if [[ -z "$identity" ]]; then
  available=$(security find-identity -v -p codesigning)
  for kind in "Developer ID Application" "Apple Development"; do
    identity=$(print -r -- "$available" | awk -v kind="$kind" 'index($0, "\"" kind) { print $2; exit }')
    [[ -n "$identity" ]] && break
  done
fi
# With no certificate, sign for this Mac only. Accessibility must then be allowed again after each build.
[[ -n "$identity" ]] || identity="-"

flags=(-c release --arch arm64 --arch x86_64)
swift build "${flags[@]}" --product AutoFillMyCode
binary="$(swift build "${flags[@]}" --show-bin-path)/AutoFillMyCode"

app=build/AutoFillMyCode.app
rm -rf "$app" build/AppIcon.iconset
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/AutoFillMyCode"
strip -x "$app/Contents/MacOS/AutoFillMyCode"
swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
cp LICENSE "$app/Contents/Resources/LICENSE"
cp packaging/Info.plist "$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "${BUILD_NUMBER:-1}" "$app/Contents/Info.plist"

timestamp=--timestamp=none
[[ "${RELEASE:-}" == 1 ]] && timestamp=--timestamp
codesign --force --sign "$identity" --options runtime "$timestamp" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app ($version)"
