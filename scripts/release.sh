#!/bin/bash

# Main release orchestration script
# Usage: ./scripts/release.sh [--major|--minor|--patch] [--version X.Y.Z] [--skip-upload] [--dry-run]

source "$(dirname "$0")/common.sh"

VERSION_TYPE="patch"
CUSTOM_VERSION=""
SKIP_UPLOAD=false
DRY_RUN=false
AUTO_CONFIRM=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --major|--minor|--patch)
            VERSION_TYPE="${1#--}"
            shift
            ;;
        --version)
            CUSTOM_VERSION="$2"
            shift 2
            ;;
        --skip-upload)
            SKIP_UPLOAD=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --yes|-y)
            AUTO_CONFIRM=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [options]"
            echo ""
            echo "Version Options:"
            echo "  --major       Bump major version (1.0.0 -> 2.0.0)"
            echo "  --minor       Bump minor version (1.0.0 -> 1.1.0)"  
            echo "  --patch       Bump patch version (1.0.0 -> 1.0.1) [default]"
            echo "  --version X.Y.Z  Set specific version"
            echo ""
            echo "Other Options:"
            echo "  --skip-upload Skip S3 upload step"
            echo "  --dry-run     Show what would be done without doing it"
            echo "  --yes, -y     Auto-confirm without prompting"
            echo "  --help        Show this help"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_project_root

echo -e "${BLUE}🚀 BlyncLightMenuApp Release Process${NC}"
echo -e "${BLUE}===================================${NC}"

if [[ "$DRY_RUN" == "true" ]]; then
    print_warning "DRY RUN MODE - No changes will be made"
    echo ""
fi

# Show current state
CURRENT_VERSION=$(get_current_version)
print_info "Current version: $CURRENT_VERSION"

if [[ -n "$CUSTOM_VERSION" ]]; then
    NEW_VERSION="$CUSTOM_VERSION"
else
    # Calculate new version
    IFS='.' read -ra VERSION_PARTS <<< "$CURRENT_VERSION"
    MAJOR=${VERSION_PARTS[0]:-1}
    MINOR=${VERSION_PARTS[1]:-0}
    PATCH=${VERSION_PARTS[2]:-0}
    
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

print_info "Target version: $NEW_VERSION"
echo ""

# Show planned steps
echo -e "${YELLOW}Planned Steps:${NC}"
echo -e "  1. 🔄 Bump version ($CURRENT_VERSION -> $NEW_VERSION)"
echo -e "  2. 🔨 Build application"
echo -e "  3. 📦 Create DMG installer"
echo -e "  4. 🧹 Clean up build artifacts"
echo -e "  5. 🏷️  Create git tag and push"
if [[ "$SKIP_UPLOAD" == "false" ]]; then
    echo -e "  6. ☁️  Upload to S3"
else
    echo -e "  6. ⏭️  Skip S3 upload"
fi
echo ""

if [[ "$DRY_RUN" == "true" ]]; then
    print_warning "Dry run completed - no changes made"
    exit 0
fi

# Confirm before proceeding
if [[ "$AUTO_CONFIRM" == "false" ]]; then
    read -p "Proceed with release? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Release cancelled"
        exit 0
    fi
else
    print_info "Auto-confirming release (--yes specified)"
fi

echo ""
print_info "Starting release process..."

# Step 1: Bump version
echo -e "\n${BLUE}Step 1: Bumping Version${NC}"
echo "========================================="

VERSION_ARGS=""
if [[ -n "$CUSTOM_VERSION" ]]; then
    VERSION_ARGS="--version $CUSTOM_VERSION"
else
    VERSION_ARGS="$VERSION_TYPE"
fi

BUMPED_VERSION=$(./scripts/bump-version.sh $VERSION_ARGS)
if [[ $? -ne 0 ]]; then
    print_error "Version bump failed"
    exit 1
fi

# Step 2: Build app
echo -e "\n${BLUE}Step 2: Building Application${NC}"
echo "========================================="

./scripts/build-app.sh --clean
if [[ $? -ne 0 ]]; then
    print_error "Build failed"
    exit 1
fi

# Step 3: Create DMG
echo -e "\n${BLUE}Step 3: Creating DMG${NC}"
echo "========================================="

DMG_FILE=$(./scripts/create-dmg.sh --version "$NEW_VERSION")
if [[ $? -ne 0 ]]; then
    print_error "DMG creation failed"
    exit 1
fi

# Step 4: Cleanup build artifacts before git operations
print_info "Cleaning up build artifacts before commit..."
rm -rf "${APP_NAME}.xcarchive"

# Step 5: Git tag
echo -e "\n${BLUE}Step 5: Creating Git Tag${NC}"
echo "========================================="

TAG_NAME=$(./scripts/git-tag.sh --version "$NEW_VERSION" --push --commit-changes)
if [[ $? -ne 0 ]]; then
    print_error "Git tagging failed"
    exit 1
fi

# Step 6: Upload to S3 (if not skipped)
if [[ "$SKIP_UPLOAD" == "false" ]]; then
    echo -e "\n${BLUE}Step 6: Uploading to S3${NC}"
    echo "========================================="
    
    ./scripts/upload-to-s3.sh "$DMG_FILE"
    if [[ $? -ne 0 ]]; then
        print_warning "S3 upload failed, but release is otherwise complete"
    fi
else
    print_info "Skipping S3 upload (--skip-upload specified)"
fi

# Final summary
echo -e "\n${GREEN}🎉 RELEASE COMPLETE! 🎉${NC}"
echo "=============================="
echo -e "${BLUE}📦 Version: ${NEW_VERSION}${NC}"
echo -e "${BLUE}📁 DMG: ${DMG_FILE}${NC}"
echo -e "${BLUE}🏷️  Git Tag: ${TAG_NAME}${NC}"

DMG_SIZE=$(ls -lh "$DMG_FILE" | awk '{print $5}')
echo -e "${BLUE}📊 File Size: ${DMG_SIZE}${NC}"

echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo -e "  • Test the DMG installer: ./$DMG_FILE"
echo -e "  • Announce the release"
echo -e "  • Update documentation if needed"
echo ""