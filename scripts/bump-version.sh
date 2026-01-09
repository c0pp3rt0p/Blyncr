#!/bin/bash

# Version bumping script
# Usage: ./scripts/bump-version.sh [major|minor|patch] [--version X.Y.Z]

source "$(dirname "$0")/common.sh"

VERSION_TYPE="patch"  # default
CUSTOM_VERSION=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        major|minor|patch)
            VERSION_TYPE="$1"
            shift
            ;;
        --version)
            CUSTOM_VERSION="$2"
            shift 2
            ;;
        --help|-h)
            echo "Usage: $0 [major|minor|patch] [--version X.Y.Z]"
            echo "  major     Bump major version (1.0.0 -> 2.0.0)"
            echo "  minor     Bump minor version (1.0.0 -> 1.1.0)"
            echo "  patch     Bump patch version (1.0.0 -> 1.0.1) [default]"
            echo "  --version Set specific version (e.g., --version 1.2.3)"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_project_root

print_info "Bumping version ($VERSION_TYPE)..."

if [[ -n "$CUSTOM_VERSION" ]]; then
    NEW_VERSION="$CUSTOM_VERSION"
    print_info "Using custom version: $NEW_VERSION"
else
    CURRENT_VERSION=$(get_current_version)
    print_info "Current version: $CURRENT_VERSION"
    
    # Parse version components
    IFS='.' read -ra VERSION_PARTS <<< "$CURRENT_VERSION"
    MAJOR=${VERSION_PARTS[0]:-1}
    MINOR=${VERSION_PARTS[1]:-0}
    PATCH=${VERSION_PARTS[2]:-0}
    
    # Bump version based on type
    case $VERSION_TYPE in
        "major")
            MAJOR=$((MAJOR + 1))
            MINOR=0
            PATCH=0
            ;;
        "minor")
            MINOR=$((MINOR + 1))
            PATCH=0
            ;;
        "patch")
            PATCH=$((PATCH + 1))
            ;;
    esac
    
    NEW_VERSION="${MAJOR}.${MINOR}.${PATCH}"
fi

print_info "New version: $NEW_VERSION"

# Update version using modern Xcode project settings approach (2024 best practice)
# Avoid agvtool to prevent merge conflicts and build issues in team environments
PROJECT_FILE="${PROJECT_NAME}.xcodeproj/project.pbxproj"

print_info "Using modern approach: updating MARKETING_VERSION and CURRENT_PROJECT_VERSION directly"

# Use sed to update MARKETING_VERSION and CURRENT_PROJECT_VERSION in project.pbxproj
# This is the recommended approach for 2024 to avoid agvtool merge conflicts
sed -i '' "s/MARKETING_VERSION = [^;]*/MARKETING_VERSION = $NEW_VERSION/g" "$PROJECT_FILE"
sed -i '' "s/CURRENT_PROJECT_VERSION = [^;]*/CURRENT_PROJECT_VERSION = $NEW_VERSION/g" "$PROJECT_FILE"

# Verify the update worked
UPDATED_VERSION=$(xcodebuild -project "${PROJECT_NAME}.xcodeproj" -target "$SCHEME" -showBuildSettings 2>/dev/null | grep "MARKETING_VERSION" | sed 's/.*= //' | tr -d ' ')

if [[ "$UPDATED_VERSION" == "$NEW_VERSION" ]]; then
    print_status "Updated version to $NEW_VERSION using modern Xcode project settings"
else
    print_error "Version update verification failed. Expected: $NEW_VERSION, Got: $UPDATED_VERSION"
    exit 1
fi
echo "$NEW_VERSION"  # Output for other scripts to capture