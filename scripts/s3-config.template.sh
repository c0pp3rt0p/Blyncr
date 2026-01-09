#!/bin/bash
# S3 Upload Configuration Template
# Copy this file to s3-config.sh and fill in your values
# DO NOT commit s3-config.sh to version control

# AWS Configuration
export AWS_PROFILE="your-aws-profile-name"
export AWS_EXPECTED_ACCOUNT="000000000000"

# S3 Configuration
export S3_BUCKET="your-bucket-name"

# Signed URL duration in seconds (default: 12 hours)
export SIGNED_URL_DURATION=43200
