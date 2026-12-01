#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="${UFBROWSER_REPO:-mafjaf/ufbrowser}"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
make build

ZIP="build/UFbrowser-${VERSION}.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent build/UFbrowser.app "$ZIP"

echo "Created $ZIP"
echo "Version: $VERSION"

if [ "${1:-}" = "--publish" ]; then
    TOKEN=$(printf 'protocol=https\nhost=github.com\n\n' | git credential fill 2>/dev/null | sed -n 's/^password=//p')
    if [ -z "$TOKEN" ]; then
        echo "No GitHub credential found. Push once with git or run gh auth login." >&2
        exit 1
    fi

    TAG="v$VERSION"
    PAYLOAD=$(python3 -c 'import json,sys; print(json.dumps({"tag_name":sys.argv[1],"target_commitish":"main","name":"UFbrowser "+sys.argv[2],"body":"UFbrowser "+sys.argv[2],"draft":False,"prerelease":False}))' "$TAG" "$VERSION")
    RESPONSE=$(curl -sS -X POST \
        -H "Authorization: Bearer $TOKEN" \
        -H "Accept: application/vnd.github+json" \
        -H "User-Agent: UFbrowser" \
        "https://api.github.com/repos/$REPO/releases" \
        -d "$PAYLOAD")

    RELEASE_URL=$(printf '%s' "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("html_url",""))')
    if [ -z "$RELEASE_URL" ]; then
        printf '%s\n' "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("message","Release failed"))' >&2
        exit 1
    fi

    UPLOAD_URL=$(printf '%s' "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("upload_url",""))')
    UPLOAD_URL=${UPLOAD_URL%%\{*}
    ASSET_RESPONSE=$(curl -sS -X POST \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/zip" \
        -H "User-Agent: UFbrowser" \
        --data-binary @"$ZIP" \
        "$UPLOAD_URL?name=$(basename "$ZIP")")

    ASSET_URL=$(printf '%s' "$ASSET_RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("browser_download_url",""))')
    if [ -z "$ASSET_URL" ]; then
        printf '%s\n' "$ASSET_RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("message","Upload failed"))' >&2
        exit 1
    fi

    echo "Release: $RELEASE_URL"
    echo "Asset: $ASSET_URL"
fi
