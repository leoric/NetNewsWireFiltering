#!/usr/bin/env bash

# Run from the repository root regardless of where the script is invoked
cd "$(dirname "${BASH_SOURCE[0]}")/.."

INSTALL=false
for arg in "$@"; do
  case "$arg" in
    --install)
      INSTALL=true
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--install]" >&2
      exit 1
      ;;
  esac
done

xcodebuild -project NetNewsWire.xcodeproj \
  -scheme NetNewsWire \
  -configuration Release \
  -destination "platform=macOS" \
  -derivedDataPath build \
 -allowProvisioningUpdates \
 build \
 CODE_SIGNING_ALLOWED=NO


if [[ "$INSTALL" == true ]]; then
  SRC="build/Build/Products/Release/NetNewsWire.app"
  APP="/Applications/NetNewsWire.app"

  [ -d "$SRC" ] && \
    (
      if [ -e "$APP" ]; then
        if pgrep -xq "NetNewsWire"; then
          osascript -e 'quit app "NetNewsWire"' || exit 1
          i=0
          while pgrep -xq "NetNewsWire"; do
            [ "$i" -ge 25 ] && { echo "NetNewsWire did not quit in time" >&2; exit 1; }
            sleep 0.2
            i=$((i + 1))
          done
        fi
        trash "$APP" || exit 1
      fi
    ) && \
    mv "$SRC" "$APP" && \
    echo "Installed NetNewsWire.app to /Applications/"
fi
