#!/bin/bash

# Build application script
# Usage: ./scripts/build-app.sh [--clean]

source "$(dirname "$0")/common.sh"

CLEAN_BUILD=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --clean)
            CLEAN_BUILD=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--clean]"
            echo "  --clean   Clean previous builds before building"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_project_root

print_info "Building application..."

# Clean previous builds if requested
if [[ "$CLEAN_BUILD" == "true" ]]; then
    print_info "Cleaning previous builds..."
    [[ -d "${APP_NAME}.app" ]] && rm -rf "${APP_NAME}.app" && print_status "Removed previous app bundle"
    [[ -d "${APP_NAME}.xcarchive" ]] && rm -rf "${APP_NAME}.xcarchive" && print_status "Removed previous archive"
    [[ -f "${DMG_NAME}.dmg" ]] && rm -f "${DMG_NAME}.dmg" && print_status "Removed previous DMG"
fi

# Build and Archive
print_info "Building and archiving..."
xcodebuild -project "${PROJECT_NAME}.xcodeproj" \
           -scheme "${SCHEME}" \
           -configuration Release \
           -archivePath "./${APP_NAME}.xcarchive" \
           archive

if [[ $? -ne 0 ]]; then
    print_error "Build failed"
    exit 1
fi

# Extract app from archive
print_info "Extracting app from archive..."
cp -R "${APP_NAME}.xcarchive/Products/Applications/${APP_NAME}.app" ./

print_status "Application built successfully"
print_info "App location: ./${APP_NAME}.app"