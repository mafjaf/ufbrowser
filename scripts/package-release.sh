#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="mafjaf/ufbrowser"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
make build

ZIP="build/UFbrowser-${VERSION}.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent build/UFbrowser.app "$ZIP"

echo "Created $ZIP"
echo "Version: $VERSION"

if [ "${1:-}" = "--publish" ]; then
    gh release create "v$VERSION" "$ZIP" \
        --repo "$REPO" \
        --title "UFbrowser $VERSION" \
        --notes "UFbrowser $VERSION"
fi
