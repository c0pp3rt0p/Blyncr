#!/bin/bash

# Git tagging script
# Usage: ./scripts/git-tag.sh [--version X.Y.Z] [--push] [--commit-changes]

source "$(dirname "$0")/common.sh"

VERSION=""
PUSH_TAG=false
COMMIT_CHANGES=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --version)
            VERSION="$2"
            shift 2
            ;;
        --push)
            PUSH_TAG=true
            shift
            ;;
        --commit-changes)
            COMMIT_CHANGES=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--version X.Y.Z] [--push] [--commit-changes]"
            echo "  --version         Use specific version for tag"
            echo "  --push           Push tag and commits to origin"
            echo "  --commit-changes Commit any uncommitted changes first"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_project_root

# Get version if not provided
if [[ -z "$VERSION" ]]; then
    VERSION=$(get_current_version)
fi

print_info "Creating git tag for version $VERSION..."

# Check if tag already exists
TAG_NAME="v${VERSION}"
if git tag -l | grep -q "^${TAG_NAME}$"; then
    print_error "Tag $TAG_NAME already exists"
    exit 1
fi

# Commit changes if requested and there are changes
if [[ "$COMMIT_CHANGES" == "true" ]]; then
    if [[ -n $(git status --porcelain) ]]; then
        print_info "Committing version changes only..."
        # Only add version-related files, not build artifacts
        git add BlyncLightMenuApp.xcodeproj/project.pbxproj
        git add scripts/release-process.md || true  # May not exist in all repos
        git commit -m "Bump version to v${VERSION}"
        print_status "Version changes committed"
    else
        print_info "No changes to commit"
    fi
fi

# Check git is clean (unless we just committed changes)
if [[ "$COMMIT_CHANGES" == "false" ]]; then
    check_git_clean
fi

# Check current branch
CURRENT_BRANCH=$(git branch --show-current)
if [[ "$CURRENT_BRANCH" != "main" && "$CURRENT_BRANCH" != "master" ]]; then
    print_warning "Not on main/master branch (current: $CURRENT_BRANCH)"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Create tag
git tag -a "$TAG_NAME" -m "Release version ${VERSION}"

print_status "Git tag created: $TAG_NAME"

# Push if requested
if [[ "$PUSH_TAG" == "true" ]]; then
    print_info "Pushing commits and tags..."
    git push origin "$CURRENT_BRANCH"
    git push origin "$TAG_NAME"
    print_status "Tag and commits pushed to origin"
fi

echo "$TAG_NAME"  # Output tag name for other scripts