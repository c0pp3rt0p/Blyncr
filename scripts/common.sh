#!/bin/bash

# Common utilities and configuration for all scripts

# Configuration
export APP_NAME="Blyncr"
export PROJECT_NAME="BlyncLightMenuApp"
export SCHEME="Blyncr"
export DMG_NAME="Blyncr-Installer"
# Version is now managed through Xcode project settings, not standalone Info.plist

# Colors for output
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export BLUE='\033[0;34m'
export YELLOW='\033[1;33m'
export NC='\033[0m' # No Color

# Utility functions
print_status() { echo -e "${GREEN}✅ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
print_error() { echo -e "${RED}❌ $1${NC}"; }

# Check if we're in project root
check_project_root() {
    if [[ ! -f "${PROJECT_NAME}.xcodeproj/project.pbxproj" ]]; then
        print_error "Project file not found. Run this script from the project root directory."
        exit 1
    fi
}

# Check git working directory is clean
check_git_clean() {
    if [[ -n $(git status --porcelain) ]]; then
        print_error "Git working directory is not clean. Please commit or stash changes first."
        git status --short
        exit 1
    fi
}

# Get current version from Xcode project settings (modern approach)
get_current_version() {
    # Use xcodebuild to get MARKETING_VERSION from project settings
    local version=$(xcodebuild -project "${PROJECT_NAME}.xcodeproj" -target "$SCHEME" -showBuildSettings 2>/dev/null | grep "MARKETING_VERSION" | sed 's/.*= //' | tr -d ' ')
    
    if [[ -z "$version" ]]; then
        # Fallback: try to get from built app if it exists
        if [[ -f "${APP_NAME}.app/Contents/Info.plist" ]]; then
            version=$(plutil -extract CFBundleShortVersionString raw "${APP_NAME}.app/Contents/Info.plist" 2>/dev/null)
        fi
    fi
    
    # Default fallback
    echo "${version:-1.0.0}"
}