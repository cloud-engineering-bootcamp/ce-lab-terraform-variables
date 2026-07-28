#!/bin/bash
 
echo "=== Development Environment ==="
aws s3api get-bucket-versioning --bucket myapp-dev-bucket-hafiz-unique-id
aws s3api get-bucket-tagging --bucket myapp-dev-bucket-hafiz-unique-id
 
echo ""
echo "=== Production Environment ==="
aws s3api get-bucket-versioning --bucket myapp-prod-bucket-hafiz-unique-id
aws s3api get-bucket-tagging --bucket myapp-prod-bucket-hafiz-unique-id