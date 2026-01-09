#!/bin/bash

# Upload Blyncr DMG to S3 with account verification
# Usage: ./upload-to-s3.sh [dmg-file] [--help]
#
# SETUP:
#   1. Copy s3-config.template.sh to s3-config.sh
#   2. Edit s3-config.sh with your AWS credentials
#   3. Ensure s3-config.sh is in .gitignore (it should be)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/s3-config.sh"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Help function
show_help() {
    echo "Blyncr DMG S3 Upload Script"
    echo ""
    echo "DESCRIPTION:"
    echo "    Uploads Blyncr DMG to S3 bucket with account verification and generates a signed URL."
    echo "    Includes safety checks to prevent uploading to wrong AWS account."
    echo ""
    echo "SETUP:"
    echo "    1. Copy s3-config.template.sh to s3-config.sh"
    echo "    2. Edit s3-config.sh with your AWS profile, account ID, and bucket name"
    echo "    3. The s3-config.sh file is gitignored to protect your credentials"
    echo ""
    echo "USAGE:"
    echo "    ./upload-to-s3.sh [dmg-file] [--help]"
    echo ""
    echo "PARAMETERS:"
    echo "    dmg-file      Path to DMG file to upload (default: Blyncr-Installer.dmg)"
    echo ""
    echo "OPTIONS:"
    echo "    --help, -h    Show this help message and exit"
    echo ""
    echo "REQUIREMENTS:"
    echo "    - s3-config.sh must exist (copy from s3-config.template.sh)"
    echo "    - AWS CLI must be installed and configured"
    echo "    - AWS profile specified in config must have s3:PutObject and s3:GetObject permissions"
    echo ""
    echo "OUTPUT:"
    echo "    - Upload progress and status"
    echo "    - Signed URL valid for configured duration (default: 12 hours)"
}

# Check for help flag
if [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]] || [[ "$2" == "--help" ]] || [[ "$2" == "-h" ]]; then
    show_help
    exit 0
fi

# Load configuration
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo -e "${RED}ERROR: Configuration file not found: $CONFIG_FILE${NC}"
    echo ""
    echo "To set up:"
    echo "  1. cd $SCRIPT_DIR"
    echo "  2. cp s3-config.template.sh s3-config.sh"
    echo "  3. Edit s3-config.sh with your AWS credentials"
    exit 1
fi

source "$CONFIG_FILE"

# Validate required config values
if [[ -z "$AWS_PROFILE" ]] || [[ -z "$AWS_EXPECTED_ACCOUNT" ]] || [[ -z "$S3_BUCKET" ]]; then
    echo -e "${RED}ERROR: Missing required configuration values${NC}"
    echo "Ensure AWS_PROFILE, AWS_EXPECTED_ACCOUNT, and S3_BUCKET are set in s3-config.sh"
    exit 1
fi

# Set default for optional config
SIGNED_URL_DURATION="${SIGNED_URL_DURATION:-43200}"

# Get DMG file from command line argument or use default
DMG_FILE="${1:-Blyncr-Installer.dmg}"

echo -e "${BLUE}=== Blyncr DMG S3 Upload Script ===${NC}"

# Verify DMG file exists
if [[ ! -f "$DMG_FILE" ]]; then
    echo -e "${RED}ERROR: $DMG_FILE not found${NC}"
    echo -e "${YELLOW}Run './upload-to-s3.sh --help' for usage information${NC}"
    exit 1
fi

echo -e "${GREEN}Found $DMG_FILE${NC}"

# Verify AWS CLI is available
if ! command -v aws &> /dev/null; then
    echo -e "${RED}ERROR: AWS CLI is not installed${NC}"
    exit 1
fi

# Verify profile exists
if ! aws configure list-profiles | grep -q "$AWS_PROFILE"; then
    echo -e "${RED}ERROR: AWS profile '$AWS_PROFILE' not found${NC}"
    echo "Available profiles:"
    aws configure list-profiles
    exit 1
fi

echo -e "${GREEN}AWS profile '$AWS_PROFILE' found${NC}"

# Verify credentials are active and account matches
echo "Verifying AWS credentials..."
ACCOUNT_ID=$(aws --profile "$AWS_PROFILE" sts get-caller-identity --query 'Account' --output text 2>/dev/null)

if [[ $? -ne 0 ]]; then
    echo -e "${RED}ERROR: Failed to get AWS account information. Check your credentials.${NC}"
    exit 1
fi

if [[ "$ACCOUNT_ID" != "$AWS_EXPECTED_ACCOUNT" ]]; then
    echo -e "${RED}ERROR: Wrong AWS account!${NC}"
    echo -e "${RED}Expected: $AWS_EXPECTED_ACCOUNT${NC}"
    echo -e "${RED}Current:  $ACCOUNT_ID${NC}"
    exit 1
fi

echo -e "${GREEN}Verified AWS account: $ACCOUNT_ID${NC}"

# Verify bucket exists and is accessible
echo "Verifying S3 bucket access..."
if ! aws --profile "$AWS_PROFILE" s3 ls "s3://$S3_BUCKET" &>/dev/null; then
    echo -e "${RED}ERROR: Cannot access bucket '$S3_BUCKET'${NC}"
    exit 1
fi

echo -e "${GREEN}S3 bucket '$S3_BUCKET' is accessible${NC}"

# Get file size for progress
FILE_SIZE=$(stat -f%z "$DMG_FILE" 2>/dev/null || stat -c%s "$DMG_FILE" 2>/dev/null)
FILE_SIZE_HUMAN=$(numfmt --to=iec-i --suffix=B $FILE_SIZE 2>/dev/null || echo "$FILE_SIZE bytes")
echo "File size: $FILE_SIZE_HUMAN"

# Upload file to S3
echo -e "\n${YELLOW}Uploading $DMG_FILE to s3://$S3_BUCKET/${NC}"
aws --profile "$AWS_PROFILE" s3 cp "$DMG_FILE" "s3://$S3_BUCKET/" --no-progress

if [[ $? -eq 0 ]]; then
    echo -e "${GREEN}Upload completed successfully${NC}"
else
    echo -e "${RED}ERROR: Upload failed${NC}"
    exit 1
fi

# Generate signed URL
DURATION_HOURS=$((SIGNED_URL_DURATION / 3600))
echo -e "\n${YELLOW}Generating signed URL (${DURATION_HOURS} hour expiration)...${NC}"
SIGNED_URL=$(aws --profile "$AWS_PROFILE" s3 presign "s3://$S3_BUCKET/$DMG_FILE" --expires-in $SIGNED_URL_DURATION)

if [[ $? -eq 0 ]]; then
    echo -e "\n${BLUE}======================================${NC}"
    echo -e "${GREEN}SIGNED URL (${DURATION_HOURS} hours):${NC}"
    echo -e "${BLUE}======================================${NC}"
    echo "$SIGNED_URL"
    echo -e "${BLUE}======================================${NC}"
    echo -e "\n${GREEN}All operations completed successfully!${NC}"
else
    echo -e "${RED}ERROR: Failed to generate signed URL${NC}"
    exit 1
fi
