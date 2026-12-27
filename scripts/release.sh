#!/bin/zsh
# Builds, notarizes, and zips a release. Publishes nothing.
#
# Needs a "Developer ID Application" certificate, and notary credentials saved once with:
#   xcrun notarytool store-credentials autofillmycode
set -euo pipefail
cd "${0:A:h}/.."

identity=$(security find-identity -v -p codesigning | awk '/"Developer ID Application/ { print $2; exit }')
[[ -n "$identity" ]] || { echo "No Developer ID Application certificate found." >&2; exit 1; }

swift test
RELEASE=1 SIGNING_IDENTITY="$identity" ./scripts/build.sh

app=build/AutoFillMyCode.app
zip=build/AutoFillMyCode.zip # The website links to this exact name.
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
xcrun notarytool submit "$zip" --keychain-profile "${NOTARY_PROFILE:-autofillmycode}" --wait
xcrun stapler staple "$app"
spctl --assess --type execute --verbose "$app"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
shasum -a 256 "$zip"
