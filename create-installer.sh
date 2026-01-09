#!/bin/bash

# BlyncLightMenuApp Installer Creation Script
# Creates a professional DMG installer for distribution

set -e  # Exit on any error

# Configuration
APP_NAME="Blyncr"
PROJECT_NAME="BlyncLightMenuApp"
SCHEME="Blyncr"
DMG_NAME="Blyncr-Installer"
VERSION=$(date +"%Y.%m.%d")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 BlyncLightMenuApp Installer Creation Script${NC}"
echo -e "${BLUE}================================================${NC}"

# Save the project root directory before any directory changes
PROJECT_ROOT="$(pwd)"

# Function to print status
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if we're in the right directory
if [[ ! -f "${PROJECT_NAME}.xcodeproj/project.pbxproj" ]]; then
    print_error "Project file not found. Run this script from the project root directory."
    exit 1
fi

print_info "Starting build and installer creation process..."

# Step 1: Clean previous builds
print_info "Cleaning previous builds..."
if [[ -d "${APP_NAME}.app" ]]; then
    rm -rf "${APP_NAME}.app"
    print_status "Removed previous app bundle"
fi

if [[ -d "${APP_NAME}.xcarchive" ]]; then
    rm -rf "${APP_NAME}.xcarchive"
    print_status "Removed previous archive"
fi

if [[ -f "${DMG_NAME}.dmg" ]]; then
    rm -f "${DMG_NAME}.dmg"
    print_status "Removed previous DMG"
fi

# Step 2: Build and Archive
print_info "Building and archiving the app..."
xcodebuild -project "${PROJECT_NAME}.xcodeproj" \
           -scheme "${SCHEME}" \
           -configuration Release \
           -archivePath "./${APP_NAME}.xcarchive" \
           archive

if [[ $? -eq 0 ]]; then
    print_status "Archive created successfully"
else
    print_error "Archive failed"
    exit 1
fi

# Step 3: Extract app from archive
print_info "Extracting app from archive..."
cp -R "${APP_NAME}.xcarchive/Products/Applications/${APP_NAME}.app" ./
print_status "App extracted to project directory"

# Step 4: Create temporary DMG staging directory
print_info "Creating DMG staging directory..."
TEMP_DIR=$(mktemp -d)
STAGING_DIR="${TEMP_DIR}/dmg_staging"
mkdir -p "${STAGING_DIR}"

# Step 5: Copy app to staging directory
cp -R "${APP_NAME}.app" "${STAGING_DIR}/"

# Step 6: Create Applications symlink for easy installation
ln -s "/Applications" "${STAGING_DIR}/Applications"
print_status "Created Applications symlink"

# Step 6.5: Create custom background image
print_info "Creating custom DMG background..."
cat > "${STAGING_DIR}/.background_creator.py" << 'PYEOF'
#!/usr/bin/env python3
import os
from PIL import Image, ImageDraw, ImageFont
import sys

def create_dmg_background():
    # Create a 500x300 background image with clean design
    width, height = 500, 300
    img = Image.new('RGB', (width, height), color='#f9f9f9')  # Clean light background
    draw = ImageDraw.Draw(img)
    
    # Draw subtle gradient for depth
    for y in range(height):
        shade = 249 - int(y * 10 / height)  # Subtle gradient from 249 to 239
        color = (shade, shade, shade)
        draw.line([(0, y), (width, y)], fill=color)
    
    # Define positions (matching the AppleScript coordinates)
    app_x, app_y = 150, 150
    apps_x, apps_y = 350, 150
    
    # Draw connection arrow from app to Applications
    arrow_color = '#007AFF'  # Apple blue
    arrow_width = 3
    
    # Arrow body - horizontal line
    arrow_start_x = app_x + 60  # Start after app icon
    arrow_end_x = apps_x - 60   # End before Applications icon
    arrow_y = app_y
    
    draw.line([(arrow_start_x, arrow_y), (arrow_end_x, arrow_y)], fill=arrow_color, width=arrow_width)
    
    # Arrow head - triangle pointing right
    head_size = 12
    arrow_head = [
        (arrow_end_x, arrow_y),
        (arrow_end_x - head_size, arrow_y - head_size//2),
        (arrow_end_x - head_size, arrow_y + head_size//2)
    ]
    draw.polygon(arrow_head, fill=arrow_color)
    
    # Add instructional text
    try:
        # Try different system fonts
        font_paths = [
            '/System/Library/Fonts/SF-Pro-Display-Regular.otf',
            '/System/Library/Fonts/Helvetica.ttc',
            '/Library/Fonts/Arial.ttf'
        ]
        font = None
        for font_path in font_paths:
            try:
                font = ImageFont.truetype(font_path, 14)
                break
            except:
                continue
        if font is None:
            font = ImageFont.load_default()
    except:
        font = ImageFont.load_default()
    
    # Main instruction text
    main_text = "Drag Blyncr to Applications to install"
    text_bbox = draw.textbbox((0, 0), main_text, font=font)
    text_width = text_bbox[2] - text_bbox[0]
    text_x = (width - text_width) // 2
    draw.text((text_x, height - 60), main_text, fill='#333333', font=font)
    
    # Secondary instruction
    try:
        small_font = ImageFont.truetype('/System/Library/Fonts/Helvetica.ttc', 11)
    except:
        small_font = font
    
    sub_text = "Then launch from Applications folder"
    sub_bbox = draw.textbbox((0, 0), sub_text, font=small_font)
    sub_width = sub_bbox[2] - sub_bbox[0]
    sub_x = (width - sub_width) // 2
    draw.text((sub_x, height - 40), sub_text, fill='#666666', font=small_font)
    
    # Save the background
    bg_dir = os.path.join(os.path.dirname(__file__), '.background')
    os.makedirs(bg_dir, exist_ok=True)
    bg_path = os.path.join(bg_dir, 'dmg_background.png')
    img.save(bg_path)
    print(f"Background image saved to: {bg_path}")

if __name__ == '__main__':
    create_dmg_background()
PYEOF

# Create the background image using Python/PIL if available
if command -v python3 >/dev/null && python3 -c "import PIL" 2>/dev/null; then
    cd "${STAGING_DIR}"
    python3 .background_creator.py
    rm .background_creator.py
    # Hide the background folder so it doesn't show in the DMG
    chflags hidden .background
    cd "${PROJECT_ROOT}"  # GO BACK TO PROJECT ROOT!
    print_status "Created custom background image"
else
    print_warning "Python3/PIL not available, using simple background"
    mkdir -p "${STAGING_DIR}/.background"
    # Create a simple colored background as fallback
    cat > "${STAGING_DIR}/.background/dmg_background.png" << 'EOF'
# This would be a simple solid color - but let's skip it for now
EOF
fi

# Skip README file for cleaner DMG appearance
# (Installation instructions will be shown via background image and positioning)

# Step 8: Create the DMG
print_info "Creating DMG installer..."

# Create the DMG in the project root directory
FINAL_DMG_PATH="${PROJECT_ROOT}/${DMG_NAME}.dmg"
print_info "Creating DMG from staging directory"

# Create the DMG - hdiutil often ignores the target path, so we'll create with just the name
# and then move it to the correct location
hdiutil create -srcfolder "${STAGING_DIR}" \
               -volname "${APP_NAME}" \
               -fs HFS+ \
               -format UDZO \
               -imagekey zlib-level=9 \
               "${DMG_NAME}"

# Find where hdiutil actually created the file and move it to the project root
CREATED_DMG=""
if [[ -f "${STAGING_DIR}/${DMG_NAME}.dmg" ]]; then
    CREATED_DMG="${STAGING_DIR}/${DMG_NAME}.dmg"
    print_info "Found DMG in staging directory"
elif [[ -f "${DMG_NAME}.dmg" ]]; then
    CREATED_DMG="${DMG_NAME}.dmg" 
    print_info "Found DMG in current directory"
elif [[ -f "${FINAL_DMG_PATH}" ]]; then
    CREATED_DMG="${FINAL_DMG_PATH}"
    print_info "DMG created in target location"
fi

# Move to final location if needed
if [[ -n "${CREATED_DMG}" && "${CREATED_DMG}" != "${FINAL_DMG_PATH}" ]]; then
    mv "${CREATED_DMG}" "${FINAL_DMG_PATH}"
    if [[ $? -eq 0 ]]; then
        print_status "Moved DMG to project root"
    else
        print_error "Failed to move DMG to project root"
        exit 1
    fi
fi

if [[ -f "${FINAL_DMG_PATH}" ]]; then
    print_status "DMG created successfully at ${FINAL_DMG_PATH}"
    
    # Now try to customize it by mounting - use the FINAL_DMG_PATH
    print_info "Attempting to customize DMG appearance..."
    MOUNT_DIR=$(mktemp -d)
    if hdiutil attach "${FINAL_DMG_PATH}" -noautoopen -mountpoint "${MOUNT_DIR}" >/dev/null 2>&1; then
        print_status "DMG mounted for customization"
        
        # Customize the DMG view with better AppleScript
        osascript << EOF >/dev/null 2>&1 || print_warning "DMG customization failed"
tell application "Finder"
    try
        tell disk "${APP_NAME}"
            open
            delay 3
            set current view of container window to icon view
            set toolbar visible of container window to false
            set statusbar visible of container window to false
            set the bounds of container window to {400, 100, 900, 400}
            set theViewOptions to the icon view options of container window
            set arrangement of theViewOptions to not arranged
            set icon size of theViewOptions to 96
            try
                set background picture of theViewOptions to file ".background:dmg_background.png"
            on error
                -- Fallback: try alternative background reference
                try
                    set background picture of theViewOptions to file ".background/dmg_background.png"
                end try
            end try
            -- Position items
            set position of item "${APP_NAME}.app" of container window to {150, 150}
            set position of item "Applications" of container window to {350, 150}
            -- Hide any unwanted items
            try
                set visible of item ".background" to false
            end try
            try
                set visible of item ".fseventsd" to false
            end try
            delay 2
            close
            delay 1
            open
            update without registering applications
            delay 2
            close
        end tell
    end try
end tell
EOF
        
        # Unmount
        hdiutil detach "${MOUNT_DIR}" >/dev/null 2>&1
        print_status "DMG customization completed"
    else
        print_warning "Could not mount DMG for customization, but DMG was created successfully"
    fi
else
    print_error "Failed to create DMG"
    exit 1
fi

# DMG creation is now complete above

# Step 11: Cleanup
print_info "Cleaning up temporary files..."
rm -rf "${TEMP_DIR}"
rm -rf "${APP_NAME}.xcarchive"

# Step 12: Final verification
if [[ -f "${FINAL_DMG_PATH}" ]]; then
    DMG_SIZE=$(ls -lh "${FINAL_DMG_PATH}" | awk '{print $5}')
    print_status "DMG created successfully: ${DMG_NAME}.dmg (${DMG_SIZE})"
    
    echo ""
    echo -e "${GREEN}🎉 SUCCESS! Your installer is ready!${NC}"
    echo -e "${BLUE}📦 File: ${DMG_NAME}.dmg${NC}"
    echo -e "${BLUE}📍 Location: ${FINAL_DMG_PATH}${NC}"
    echo -e "${BLUE}📧 Ready to email to your friend!${NC}"
    echo ""
    echo -e "${YELLOW}TESTING:${NC}"
    echo -e "  • Double-click the DMG to test"
    echo -e "  • Drag the app to Applications"
    echo -e "  • Launch and verify functionality"
    echo ""
    echo -e "${YELLOW}DISTRIBUTION:${NC}"
    echo -e "  • Email the DMG file directly"
    echo -e "  • Or upload to cloud storage and share link"
    
else
    print_error "DMG creation failed"
    exit 1
fi