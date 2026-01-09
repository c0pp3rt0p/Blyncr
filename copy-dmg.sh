#!/bin/bash

# copy-dmg.sh - Copy archived DMG to project directory

set -e

# Define paths
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCHIVE_PATH="$PROJECT_DIR/BlyncLightMenuApp.xcarchive"
EXPORTED_APP_PATH="$PROJECT_DIR/Blyncr.app"
DMG_PATH="$PROJECT_DIR/Blyncr-Installer.dmg"

echo "🔍 Looking for archived app and DMG..."

# Check if the DMG exists
if [[ ! -f "$DMG_PATH" ]]; then
    echo "❌ Error: DMG not found at $DMG_PATH"
    echo "   Please ensure the DMG file exists before copying"
    exit 1
fi

# Copy DMG for deployment
DEPLOYMENT_DMG="$PROJECT_DIR/Blyncr-Installer-Deploy.dmg"

echo "📦 Copying DMG for deployment..."
cp "$DMG_PATH" "$DEPLOYMENT_DMG"

echo "✅ DMG copied successfully!"
echo "   Source: $DMG_PATH"
echo "   Deployment copy: $DEPLOYMENT_DMG"
echo ""
echo "🚀 Ready for S3 upload:"
echo "   File: $(basename "$DEPLOYMENT_DMG")"
echo "   Size: $(du -h "$DEPLOYMENT_DMG" | cut -f1)"