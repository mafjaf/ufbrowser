#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="UFbrowser"
TARGET="arm64-apple-macosx14.0"
CONFIG="${1:-release}"

CACHE="$HOME/Library/Caches/UFbrowser"
PATCHED_SDK="$CACHE/MacOSX.sdk"
OVERLAY="$CACHE/module-overlay.yaml"
EMPTY_MODULEMAP="$CACHE/empty.modulemap"

mkdir -p "$CACHE" build

if [ ! -d "$PATCHED_SDK" ]; then
    BASE_SDK="$(xcrun --show-sdk-path)"
    BASE_SDK="$(cd "$BASE_SDK" && pwd -P)"
    cp -cR "$BASE_SDK" "$PATCHED_SDK"

    COMPILER_SWIFT_TAG="$(xcrun swiftc --version | sed -n 's/.*(swiftlang-\([^ ]*\).*/\1/p' | head -1)"
    COMPILER_CLANG_TAG="$(xcrun swiftc --version | sed -n 's/.*(clang-\([^ ]*\).*/\1/p' | head -1)"
    if [ -n "$COMPILER_SWIFT_TAG" ]; then
        find "$PATCHED_SDK" -name '*.swiftinterface' -print0 | xargs -0 sed -i '' \
            -e "s/swiftlang-[0-9][^ ]*/swiftlang-$COMPILER_SWIFT_TAG/g" \
            -e "s/clang-[0-9][^ ]*/clang-$COMPILER_CLANG_TAG/g"
    fi
fi

: > "$EMPTY_MODULEMAP"
cat > "$OVERLAY" <<EOF
{
  "version": 0,
  "roots": [
    {
      "type": "file",
      "name": "/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap",
      "external-contents": "$EMPTY_MODULEMAP"
    }
  ]
}
EOF

if [ "$CONFIG" = "release" ]; then
    OPT_FLAGS=(-O)
else
    OPT_FLAGS=(-Onone)
fi

SOURCES=$(find Sources -name '*.swift')

xcrun swiftc -parse-as-library "${OPT_FLAGS[@]}" \
    -vfsoverlay "$OVERLAY" -target "$TARGET" -sdk "$PATCHED_SDK" \
    -framework SwiftUI -framework WebKit -framework AppKit -framework Network \
    $SOURCES -o "build/$APP_NAME"

APP="$PWD/build/$APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "build/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/blocker-rules.json "$APP/Contents/Resources/blocker-rules.json"
if [ -d Resources/userscripts ]; then
    cp -R Resources/userscripts "$APP/Contents/Resources/userscripts"
fi
for lproj in Resources/*.lproj; do
    if [ -d "$lproj" ]; then
        cp -R "$lproj" "$APP/Contents/Resources/"
    fi
done

strip -x "$APP/Contents/MacOS/$APP_NAME" 2>/dev/null || true
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || codesign --force --sign - "$APP"

echo "Built $APP"
