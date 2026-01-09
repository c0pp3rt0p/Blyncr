# BlyncLightMenuApp Release Process

This guide walks you through the complete release process for BlyncLightMenuApp, from version bumping to deployment.

## Quick Start

For most releases, you'll use the main orchestration script:

```bash
# Standard patch release (1.0.0 → 1.0.1)
./scripts/release.sh

# See what would happen without making changes
./scripts/release.sh --dry-run
```

## Prerequisites

Before creating a release:

1. **Clean Git State**: Ensure all changes are committed
2. **Working Directory**: Run scripts from the project root directory
3. **S3 Credentials**: Ensure `upload-to-s3.sh` is configured (if uploading)
4. **Dependencies**: Python3 with PIL for custom DMG backgrounds (optional)

## Release Types

### Patch Release (Bug Fixes)
For bug fixes and minor updates:
```bash
./scripts/release.sh --patch
# or simply
./scripts/release.sh
```
**Example**: `1.2.3` → `1.2.4`

### Minor Release (New Features)
For new features that don't break existing functionality:
```bash
./scripts/release.sh --minor
```
**Example**: `1.2.3` → `1.3.0`

### Major Release (Breaking Changes)
For major changes or breaking updates:
```bash
./scripts/release.sh --major
```
**Example**: `1.2.3` → `2.0.0`

### Custom Version
For specific version numbers:
```bash
./scripts/release.sh --version 2.1.0
```

## Complete Release Process

The `release.sh` script performs these steps automatically:

### 1. 🔄 Version Bumping
- Updates `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in Xcode project settings
- Uses Apple's `agvtool` (Automatic Versioning Tool) for reliable version management
- Follows semantic versioning (MAJOR.MINOR.PATCH)

### 2. 🔨 Application Building
- Cleans previous builds
- Creates Release configuration archive
- Extracts app bundle from archive

### 3. 📦 DMG Creation
- Creates staging directory with app and Applications symlink
- Generates custom background image (if Python/PIL available)
- Creates compressed DMG with version in filename
- Customizes DMG appearance with AppleScript

### 4. 🏷️ Git Tagging
- **First**: Commits version bump changes to git
- **Then**: Creates annotated git tag (e.g., `v1.2.3`) pointing to that commit
- **Finally**: Pushes commits and tags to origin

**Important**: The tag must reference the commit that contains the version changes, not the state before the version bump.

### 5. ☁️ S3 Upload
- Uploads DMG to S3 using existing `upload-to-s3.sh` script
- Can be skipped with `--skip-upload` flag

## Individual Script Usage

You can also run individual steps:

### Version Bumping Only
```bash
./scripts/bump-version.sh patch        # 1.0.0 → 1.0.1
./scripts/bump-version.sh minor        # 1.0.0 → 1.1.0  
./scripts/bump-version.sh major        # 1.0.0 → 2.0.0
./scripts/bump-version.sh --version 2.1.3
```

### Building Only
```bash
./scripts/build-app.sh --clean         # Clean previous builds first
```

### DMG Creation Only
```bash
./scripts/create-dmg.sh --version 1.2.3
./scripts/create-dmg.sh --simple       # Skip custom background
```

### Git Tagging Only
```bash
./scripts/git-tag.sh --version 1.2.3 --push --commit-changes
```

### S3 Upload Only
```bash
./scripts/upload-to-s3.sh Blyncr-Installer-v1.2.3.dmg
```

## Advanced Options

### Dry Run
See what would happen without making changes:
```bash
./scripts/release.sh --dry-run
```

### Skip S3 Upload
Create release without uploading:
```bash
./scripts/release.sh --skip-upload
```

### Help Information
Get detailed help for any script:
```bash
./scripts/release.sh --help
./scripts/bump-version.sh --help
# etc.
```

## Example Workflows

### Emergency Patch Release
```bash
# Quick patch for critical bug fix
./scripts/release.sh --patch
```

### Feature Release with Testing
```bash
# 1. Create release without upload for testing
./scripts/release.sh --minor --skip-upload

# 2. Test the DMG thoroughly
open Blyncr-Installer-v1.3.0.dmg

# 3. Upload manually after testing
./scripts/upload-to-s3.sh Blyncr-Installer-v1.3.0.dmg
```

### Pre-release Testing
```bash
# 1. See what version would be created
./scripts/release.sh --dry-run

# 2. Create individual components for testing
./scripts/bump-version.sh minor
./scripts/build-app.sh --clean
./scripts/create-dmg.sh

# 3. Test thoroughly, then commit and tag
git add . 
git commit -m "chore: bump version to 1.3.0 for release"
git tag -a v1.3.0 -m "Release version 1.3.0"
git push origin main
git push origin v1.3.0

# 4. Upload to S3
./scripts/upload-to-s3.sh Blyncr-Installer-v1.3.0.dmg
```

**Note**: The above manual process shows the proper sequence: commit changes first, then tag that commit.

## File Naming Convention

Generated files follow this pattern:
- **DMG**: `Blyncr-Installer-v1.2.3.dmg`
- **Git Tag**: `v1.2.3`
- **DMG Volume Name**: `Blyncr v1.2.3`

## Troubleshooting

### Common Issues

**Build Fails**
- Ensure Xcode is installed and project compiles manually
- Check for missing dependencies or code signing issues

**Git Tag Already Exists**
```bash
# Delete local and remote tag if needed
git tag -d v1.2.3
git push origin :refs/tags/v1.2.3
```

**DMG Customization Fails**
- DMG will still be created, just without custom appearance
- Ensure Python3 and PIL are installed for custom backgrounds
- AppleScript customization may fail in some environments

**S3 Upload Fails**
- Check that `scripts/upload-to-s3.sh` exists and is properly configured
- Verify AWS credentials and permissions
- Use `--skip-upload` and upload manually if needed

### Manual Cleanup

If a release fails partway through:
```bash
# Remove build artifacts
rm -rf Blyncr.app Blyncr.xcarchive *.dmg

# Reset version changes (if not committed)
git checkout -- BlyncLightMenuApp/Info.plist

# Delete tag if created but release failed
git tag -d v1.2.3
```

## Best Practices

1. **Always test DMG** before announcing release
2. **Use dry-run** for unfamiliar version changes
3. **Keep git clean** before starting release process
4. **Backup important branches** before major releases
5. **Document release notes** separately for announcements
6. **Test on clean system** to verify installer works properly
7. **Follow commit-then-tag workflow**: Always commit release changes first, then create the git tag pointing to that commit. This ensures the tag references the correct version state.

## Post-Release

After a successful release:

1. **Test the DMG** on a clean system
2. **Update documentation** with new version info
3. **Announce the release** to users
4. **Monitor for issues** and be ready for patch releases
5. **Update any distribution channels** with new version

## Support

Each script includes `--help` documentation:
```bash
./scripts/release.sh --help
```

For issues with the release process, check:
- Git status and branch
- Xcode build logs
- DMG mount/unmount issues
- S3 upload credentials and permissions