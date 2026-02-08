#!/bin/bash
set -e

APP_NAME="ClaudeUsageMonitor"
BUNDLE="${APP_NAME}.app"

# Check for Xcode CLI tools
if ! xcode-select -p &>/dev/null; then
    echo "Error: Xcode Command Line Tools not found."
    echo "Install with: xcode-select --install"
    exit 1
fi

# Check for Swift compiler
if ! command -v swiftc &>/dev/null; then
    echo "Error: Swift compiler not found."
    echo "Install Xcode Command Line Tools: xcode-select --install"
    exit 1
fi

build() {
    echo "Building ${APP_NAME}..."
    mkdir -p "${BUNDLE}/Contents/MacOS"
    swiftc -O -o "${BUNDLE}/Contents/MacOS/${APP_NAME}" UsageMonitor.swift -framework Cocoa -framework Security
    cp Info.plist "${BUNDLE}/Contents/"
    echo "Done -> ${BUNDLE}"
}

case "${1:-build}" in
    build)
        build
        ;;
    run)
        build
        pkill -f "${APP_NAME}" 2>/dev/null || true
        sleep 0.5
        open -n "${BUNDLE}"
        ;;
    install)
        build
        echo "Installing to /Applications..."
        rm -rf "/Applications/${BUNDLE}"
        cp -R "${BUNDLE}" /Applications/
        echo "Installed -> /Applications/${BUNDLE}"
        ;;
    dmg)
        build
        echo "Creating DMG..."
        rm -rf dmg-staging "${APP_NAME}.dmg"
        mkdir -p dmg-staging
        cp -R "${BUNDLE}" dmg-staging/
        ln -s /Applications dmg-staging/Applications
        hdiutil create -volname "${APP_NAME}" -srcfolder dmg-staging -ov -format UDZO "${APP_NAME}.dmg"
        rm -rf dmg-staging
        echo "Done -> ${APP_NAME}.dmg"
        ;;
    clean)
        rm -rf "${BUNDLE}" dmg-staging "${APP_NAME}.dmg"
        echo "Cleaned"
        ;;
    *)
        echo "Usage: $0 {build|run|install|dmg|clean}"
        exit 1
        ;;
esac
