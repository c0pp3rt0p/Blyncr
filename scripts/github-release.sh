#!/bin/bash

# Create a GitHub release with DMG artifact
# Usage: ./scripts/github-release.sh [--version X.Y.Z] [--dmg path/to/file.dmg] [--draft] [--prerelease]
#
# Prerequisites:
#   - GitHub CLI (gh) must be installed and authenticated
#   - DMG file must exist

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

VERSION=""
DMG_FILE=""
IS_DRAFT=false
IS_PRERELEASE=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --version)
            VERSION="$2"
            shift 2
            ;;
        --dmg)
            DMG_FILE="$2"
            shift 2
            ;;
        --draft)
            IS_DRAFT=true
            shift
            ;;
        --prerelease)
            IS_PRERELEASE=true
            shift
            ;;
        --help|-h)
            echo "Create a GitHub release with DMG artifact"
            echo ""
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --version X.Y.Z    Version for the release (default: from Info.plist)"
            echo "  --dmg PATH         Path to DMG file (default: auto-detect)"
            echo "  --draft            Create as draft release"
            echo "  --prerelease       Mark as pre-release"
            echo "  --help             Show this help"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Check for gh CLI
if ! command -v gh &> /dev/null; then
    print_error "GitHub CLI (gh) is not installed"
    echo "Install with: brew install gh"
    exit 1
fi

# Check authentication
if ! gh auth status &>/dev/null; then
    print_error "GitHub CLI is not authenticated"
    echo "Run: gh auth login"
    exit 1
fi

check_project_root

# Get version if not specified
if [[ -z "$VERSION" ]]; then
    VERSION=$(get_current_version)
fi

TAG_NAME="v${VERSION}"
print_info "Creating release for version: $VERSION (tag: $TAG_NAME)"

# Find DMG file if not specified
if [[ -z "$DMG_FILE" ]]; then
    DMG_FILE="Blyncr-Installer-v${VERSION}.dmg"
fi

if [[ ! -f "$DMG_FILE" ]]; then
    print_error "DMG file not found: $DMG_FILE"
    echo "Build it first with: ./scripts/release.sh --skip-upload"
    exit 1
fi

print_info "DMG file: $DMG_FILE"

# Verify tag exists
if ! git rev-parse "$TAG_NAME" &>/dev/null; then
    print_warning "Tag $TAG_NAME does not exist locally"
    echo "Creating tag..."
    git tag -a "$TAG_NAME" -m "Release $VERSION"
    git push origin "$TAG_NAME"
fi

# Build release notes from recent commits
RELEASE_NOTES=$(cat <<EOF
## Blyncr $VERSION

### Installation
1. Download \`$DMG_FILE\` below
2. Open the DMG and drag Blyncr to Applications
3. Launch from Applications folder
4. Grant USB access when prompted

### Requirements
- macOS 13.0 or later
- Embrava Blync USB light device

### Changes
$(git log --oneline $(git describe --tags --abbrev=0 HEAD^ 2>/dev/null || echo "HEAD~10")..HEAD --no-decorate 2>/dev/null | head -10 | sed 's/^/- /' || echo "- Initial release")
EOF
)

# Build gh release command
GH_CMD="gh release create $TAG_NAME"
GH_CMD="$GH_CMD \"$DMG_FILE\""
GH_CMD="$GH_CMD --title \"Blyncr $VERSION\""
GH_CMD="$GH_CMD --notes \"\$RELEASE_NOTES\""

if [[ "$IS_DRAFT" == "true" ]]; then
    GH_CMD="$GH_CMD --draft"
fi

if [[ "$IS_PRERELEASE" == "true" ]]; then
    GH_CMD="$GH_CMD --prerelease"
fi

print_info "Creating GitHub release..."

# Execute release creation
if [[ "$IS_DRAFT" == "true" ]]; then
    if [[ "$IS_PRERELEASE" == "true" ]]; then
        gh release create "$TAG_NAME" "$DMG_FILE" --title "Blyncr $VERSION" --notes "$RELEASE_NOTES" --draft --prerelease
    else
        gh release create "$TAG_NAME" "$DMG_FILE" --title "Blyncr $VERSION" --notes "$RELEASE_NOTES" --draft
    fi
elif [[ "$IS_PRERELEASE" == "true" ]]; then
    gh release create "$TAG_NAME" "$DMG_FILE" --title "Blyncr $VERSION" --notes "$RELEASE_NOTES" --prerelease
else
    gh release create "$TAG_NAME" "$DMG_FILE" --title "Blyncr $VERSION" --notes "$RELEASE_NOTES"
fi

if [[ $? -eq 0 ]]; then
    print_success "GitHub release created successfully!"
    echo ""
    RELEASE_URL=$(gh release view "$TAG_NAME" --json url -q '.url')
    echo -e "${BLUE}Release URL: ${RELEASE_URL}${NC}"
else
    print_error "Failed to create GitHub release"
    exit 1
fi
