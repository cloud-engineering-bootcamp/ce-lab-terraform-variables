#!/bin/bash
 
echo "=== Development Environment ==="
aws s3api get-bucket-versioning --bucket adnan-mpapp-prod-bucket
aws s3api get-bucket-tagging --bucket adnan-mpapp-prod-bucket
 
echo ""
echo "=== Production Environment ==="
aws s3api get-bucket-versioning --bucket adnan-mpapp-prod-bucket
aws s3api get-bucket-tagging --bucket adnan-mpapp-prod-bucket