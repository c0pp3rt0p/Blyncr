#!/bin/bash

# Create DMG installer script
# Usage: ./scripts/create-dmg.sh [--version X.Y.Z] [--simple]

source "$(dirname "$0")/common.sh"

VERSION=""
SIMPLE_DMG=false

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --version)
            VERSION="$2"
            shift 2
            ;;
        --simple)
            SIMPLE_DMG=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--version X.Y.Z] [--simple]"
            echo "  --version Use specific version in DMG name"
            echo "  --simple  Create simple DMG without custom background"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

check_project_root

# Check if app exists
if [[ ! -d "${APP_NAME}.app" ]]; then
    print_error "App bundle not found. Run build-app.sh first."
    exit 1
fi

# Get version if not provided
if [[ -z "$VERSION" ]]; then
    VERSION=$(get_current_version)
fi

print_info "Creating DMG installer for version $VERSION..."

# Create staging directory
TEMP_DIR=$(mktemp -d)
STAGING_DIR="${TEMP_DIR}/dmg_staging"
mkdir -p "${STAGING_DIR}"

# Copy app and create Applications symlink
cp -R "${APP_NAME}.app" "${STAGING_DIR}/"
ln -s "/Applications" "${STAGING_DIR}/Applications"
print_status "Created Applications symlink"

# Create custom background unless simple mode
if [[ "$SIMPLE_DMG" == "false" ]]; then
    print_info "Creating custom DMG background..."
    
    # Create the background image using Python/PIL if available
    cat > "${STAGING_DIR}/.background_creator.py" << 'PYEOF'
#!/usr/bin/env python3
import os
from PIL import Image, ImageDraw, ImageFont
import sys

def create_dmg_background():
    # Create a 500x300 background image with clean design
    width, height = 500, 300
    img = Image.new('RGB', (width, height), color='#f9f9f9')
    draw = ImageDraw.Draw(img)
    
    # Draw subtle gradient
    for y in range(height):
        shade = 249 - int(y * 10 / height)
        color = (shade, shade, shade)
        draw.line([(0, y), (width, y)], fill=color)
    
    # Draw arrow from app to Applications
    app_x, app_y = 150, 150
    apps_x, apps_y = 350, 150
    arrow_color = '#007AFF'
    arrow_width = 3
    
    arrow_start_x = app_x + 60
    arrow_end_x = apps_x - 60
    arrow_y = app_y
    
    draw.line([(arrow_start_x, arrow_y), (arrow_end_x, arrow_y)], fill=arrow_color, width=arrow_width)
    
    # Arrow head
    head_size = 12
    arrow_head = [
        (arrow_end_x, arrow_y),
        (arrow_end_x - head_size, arrow_y - head_size//2),
        (arrow_end_x - head_size, arrow_y + head_size//2)
    ]
    draw.polygon(arrow_head, fill=arrow_color)
    
    # Add instructional text
    try:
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
    
    main_text = "Drag Blyncr to Applications to install"
    text_bbox = draw.textbbox((0, 0), main_text, font=font)
    text_width = text_bbox[2] - text_bbox[0]
    text_x = (width - text_width) // 2
    draw.text((text_x, height - 60), main_text, fill='#333333', font=font)
    
    try:
        small_font = ImageFont.truetype('/System/Library/Fonts/Helvetica.ttc', 11)
    except:
        small_font = font
    
    sub_text = "Then launch from Applications folder"
    sub_bbox = draw.textbbox((0, 0), sub_text, font=small_font)
    sub_width = sub_bbox[2] - sub_bbox[0]
    sub_x = (width - sub_width) // 2
    draw.text((sub_x, height - 40), sub_text, fill='#666666', font=small_font)
    
    # Save background
    bg_dir = os.path.join(os.path.dirname(__file__), '.background')
    os.makedirs(bg_dir, exist_ok=True)
    bg_path = os.path.join(bg_dir, 'dmg_background.png')
    img.save(bg_path)
    print(f"Background image saved to: {bg_path}")

if __name__ == '__main__':
    create_dmg_background()
PYEOF

    if command -v python3 >/dev/null && python3 -c "import PIL" 2>/dev/null; then
        cd "${STAGING_DIR}"
        python3 .background_creator.py
        rm .background_creator.py
        chflags hidden .background
        cd - >/dev/null
        print_status "Created custom background image"
    else
        print_warning "Python3/PIL not available, using simple background"
        mkdir -p "${STAGING_DIR}/.background"
    fi
fi

# Create the DMG with version in filename
VERSIONED_DMG_NAME="${DMG_NAME}-v${VERSION}"
print_info "Creating DMG: ${VERSIONED_DMG_NAME}.dmg"

hdiutil create -srcfolder "${STAGING_DIR}" \
               -volname "${APP_NAME} v${VERSION}" \
               -fs HFS+ \
               -format UDZO \
               -imagekey zlib-level=9 \
               "${VERSIONED_DMG_NAME}.dmg"

if [[ ! -f "${VERSIONED_DMG_NAME}.dmg" ]]; then
    print_error "DMG creation failed"
    exit 1
fi

# Customize DMG appearance unless simple mode
if [[ "$SIMPLE_DMG" == "false" ]]; then
    print_info "Customizing DMG appearance..."
    MOUNT_DIR=$(mktemp -d)
    if hdiutil attach "${VERSIONED_DMG_NAME}.dmg" -noautoopen -mountpoint "${MOUNT_DIR}" >/dev/null 2>&1; then
        print_status "DMG mounted for customization"
        
        # AppleScript to customize appearance
        osascript << EOF >/dev/null 2>&1 || print_warning "DMG customization failed"
tell application "Finder"
    try
        tell disk "${APP_NAME} v${VERSION}"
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
            end try
            set position of item "${APP_NAME}.app" of container window to {150, 150}
            set position of item "Applications" of container window to {350, 150}
            try
                set visible of item ".background" to false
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
        
        hdiutil detach "${MOUNT_DIR}" >/dev/null 2>&1
        print_status "DMG customization completed"
    else
        print_warning "Could not mount DMG for customization"
    fi
fi

# Cleanup
rm -rf "${TEMP_DIR}"

DMG_SIZE=$(ls -lh "${VERSIONED_DMG_NAME}.dmg" | awk '{print $5}')
print_status "DMG created successfully: ${VERSIONED_DMG_NAME}.dmg (${DMG_SIZE})"

echo "${VERSIONED_DMG_NAME}.dmg"  # Output filename for other scripts