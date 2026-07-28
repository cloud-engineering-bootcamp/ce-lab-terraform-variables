# Commands Flow (Solution): Lab M4.02 — Terraform Variables and Parameterization

**Name:** Hafiz Abdul Quddus

**Date:** 28-07-2026

## Objective

Deploy separate development and production Amazon S3 environments from one reusable Terraform configuration by using:

- Input variables
- Variable validation
- `.tfvars` files
- Terraform CLI workspaces
- Conditional versioning
- Resource tags
- Terraform outputs

> **Important:** Amazon S3 bucket names are globally unique. The example prefix `myapp` may already be in use. Change `bucket_prefix` in both `.tfvars` files to a unique lowercase value before applying the configuration.

---

## Prerequisites

Confirm that the required tools and AWS credentials are available:

```bash
terraform version
aws --version
aws sts get-caller-identity
```

Expected:

- Terraform `1.6.0` or later
- AWS CLI installed
- Valid AWS credentials
- Permission to create, tag, configure, and delete S3 buckets

---

## Final Project Structure

```text
m4-02-terraform-variables/
├── .gitignore
├── README.md
├── command-flow.md
├── compare-environments.sh
├── dev.tfvars
├── main.tf
├── outputs.tf
├── prod.tfvars
└── variables.tf
```

---

## Step 1: Create the Lab Directory

```bash
mkdir -p ~/ce-labs/m4-02-terraform-variables
cd ~/ce-labs/m4-02-terraform-variables

git init
```

### Explanation

This creates the project directory, enters it, and initializes a local Git repository.

---

## Step 2: Create the Provider Configuration

Create `main.tf`:

```bash
cat > main.tf <<'EOF'
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  bucket_name = "${var.bucket_prefix}-${var.environment}-bucket"
}

resource "aws_s3_bucket" "main" {
  bucket = local.bucket_name

  tags = merge(
    var.tags,
    {
      Name        = local.bucket_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

resource "aws_s3_bucket_versioning" "main" {
  bucket = aws_s3_bucket.main.id

  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
EOF
```

### Explanation

This configuration:

- Requires Terraform `1.6.0` or later.
- Uses AWS Provider version `5.x`.
- Reads the AWS Region from a variable.
- Builds the bucket name from the prefix and environment.
- Creates an S3 bucket.
- enables or disables versioning based on a Boolean variable.
- Blocks all forms of public access.
- Combines user-provided tags with standard Terraform tags.

> `Disabled` is suitable here because the development and production buckets are created in separate workspace states. An S3 bucket that has already had versioning enabled cannot later return to a never-versioned state; it can only be suspended.

---

## Step 3: Define Input Variables

Create `variables.tf`:

```bash
cat > variables.tf <<'EOF'
variable "aws_region" {
  description = "AWS Region in which resources will be created"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment: dev, staging, or prod"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "bucket_prefix" {
  description = "Globally unique prefix used in the S3 bucket name"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.bucket_prefix))
    error_message = "Bucket prefix must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "enable_versioning" {
  description = "Whether S3 bucket versioning is enabled"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags to apply to resources"
  type        = map(string)
  default     = {}
}
EOF
```

### Explanation

The variables make the configuration reusable. Validation prevents unsupported environment names and invalid characters in the bucket prefix.

---

## Step 4: Create Terraform Outputs

Create `outputs.tf`:

```bash
cat > outputs.tf <<'EOF'
output "bucket_id" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.main.id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.main.arn
}

output "bucket_region" {
  description = "AWS Region in which the bucket is deployed"
  value       = aws_s3_bucket.main.region
}

output "versioning_enabled" {
  description = "Whether versioning was requested for the environment"
  value       = var.enable_versioning
}
EOF
```

### Explanation

Terraform displays these values after a successful deployment. They can also be read later with:

```bash
terraform output
```

---

## Step 5: Create the Development Configuration

Create `dev.tfvars`:

```bash
cat > dev.tfvars <<'EOF'
environment       = "dev"
bucket_prefix     = "myapp"
enable_versioning = false
aws_region        = "us-east-1"

tags = {
  Owner   = "DevTeam"
  Project = "CloudBootcamp"
  Cost    = "Development"
}
EOF
```

### Development Characteristics

- Development environment
- Versioning not enabled
- Development ownership and cost tags
- Lower data-protection requirements than production

> Replace `myapp` with a unique prefix if necessary. Use the same prefix in `prod.tfvars`.

---

## Step 6: Create the Production Configuration

Create `prod.tfvars`:

```bash
cat > prod.tfvars <<'EOF'
environment       = "prod"
bucket_prefix     = "myapp"
enable_versioning = true
aws_region        = "us-east-1"

tags = {
  Owner   = "PlatformTeam"
  Project = "CloudBootcamp"
  Cost    = "Production"
  Backup  = "Daily"
}
EOF
```

### Production Characteristics

- Production environment
- Versioning enabled for data protection
- Production ownership and cost tags
- Additional backup classification tag

---

## Step 7: Create `.gitignore`

```bash
cat > .gitignore <<'EOF'
# Terraform working directory
.terraform/

# Terraform state files
*.tfstate
*.tfstate.*

# Terraform plan files
*.tfplan

# Terraform crash logs
crash.log
crash.*.log

# Local override files
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Local test files
test-dev.txt
test-prod.txt

# Operating-system and editor files
.DS_Store
.vscode/
.idea/
EOF
```

### Explanation

Terraform state may contain sensitive infrastructure information and must not be committed. The `.terraform.lock.hcl` file is intentionally **not** ignored and should normally be committed.

---

## Step 8: Initialize and Validate Terraform

```bash
terraform init
terraform fmt -recursive
terraform validate
```

### Expected Result

```text
Success! The configuration is valid.
```

Terraform initialization also creates `.terraform.lock.hcl`.

---

## Step 9: Deploy the Development Environment

Create or select the `dev` workspace:

```bash
terraform workspace new dev 2>/dev/null || terraform workspace select dev
terraform workspace show
```

Expected current workspace:

```text
dev
```

Create and review the development plan:

```bash
terraform plan \
  -var-file="dev.tfvars" \
  -out="dev.tfplan"
```

Apply the reviewed plan:

```bash
terraform apply "dev.tfplan"
```

### Expected Result

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

Example outputs:

```text
bucket_arn          = "arn:aws:s3:::myapp-dev-bucket"
bucket_id           = "myapp-dev-bucket"
bucket_region       = "us-east-1"
versioning_enabled  = false
```

The actual bucket name depends on the unique prefix used in `dev.tfvars`.

---

## Step 10: Verify the Development Deployment

Store the Terraform output in a shell variable:

```bash
DEV_BUCKET=$(terraform output -raw bucket_id)
echo "$DEV_BUCKET"
```

Confirm that the bucket exists:

```bash
aws s3api head-bucket --bucket "$DEV_BUCKET"
echo "Development bucket exists."
```

Check versioning:

```bash
aws s3api get-bucket-versioning \
  --bucket "$DEV_BUCKET" \
  --no-cli-pager
```

For a bucket that has never had versioning enabled, AWS CLI may return:

```json
{}
```

Upload a test object:

```bash
echo "Dev test file" > test-dev.txt

aws s3 cp \
  test-dev.txt \
  "s3://$DEV_BUCKET/test-dev.txt"
```

Verify the upload:

```bash
aws s3 ls "s3://$DEV_BUCKET/"
```

Expected: `test-dev.txt` is listed.

---

## Step 11: Deploy the Production Environment

Create or select the `prod` workspace:

```bash
terraform workspace new prod 2>/dev/null || terraform workspace select prod
terraform workspace show
```

Expected current workspace:

```text
prod
```

Create and review the production plan:

```bash
terraform plan \
  -var-file="prod.tfvars" \
  -out="prod.tfplan"
```

Review the important differences:

- Bucket name ends with `-prod-bucket`.
- Versioning is enabled.
- Production tags are applied.
- A separate Terraform state is used.

Apply the reviewed plan:

```bash
terraform apply "prod.tfplan"
```

### Expected Result

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

Example outputs:

```text
bucket_arn          = "arn:aws:s3:::myapp-prod-bucket"
bucket_id           = "myapp-prod-bucket"
bucket_region       = "us-east-1"
versioning_enabled  = true
```

---

## Step 12: Verify the Production Deployment

Store the production bucket name:

```bash
PROD_BUCKET=$(terraform output -raw bucket_id)
echo "$PROD_BUCKET"
```

Check the versioning status:

```bash
aws s3api get-bucket-versioning \
  --bucket "$PROD_BUCKET" \
  --no-cli-pager
```

Expected:

```json
{
  "Status": "Enabled"
}
```

Upload the first version:

```bash
echo "Version 1" > test-prod.txt

aws s3 cp \
  test-prod.txt \
  "s3://$PROD_BUCKET/test-prod.txt"
```

Upload a second version using the same object key:

```bash
echo "Version 2" > test-prod.txt

aws s3 cp \
  test-prod.txt \
  "s3://$PROD_BUCKET/test-prod.txt"
```

List all object versions:

```bash
aws s3api list-object-versions \
  --bucket "$PROD_BUCKET" \
  --prefix "test-prod.txt" \
  --query 'Versions[].{VersionId:VersionId,IsLatest:IsLatest,LastModified:LastModified,Size:Size}' \
  --output table \
  --no-cli-pager
```

Expected: two versions of `test-prod.txt` are displayed.

---

## Step 13: Create the Environment Comparison Script

Create `compare-environments.sh`:

```bash
cat > compare-environments.sh <<'EOF'
#!/usr/bin/env bash

set -euo pipefail

ORIGINAL_WORKSPACE=$(terraform workspace show)

restore_workspace() {
  terraform workspace select "$ORIGINAL_WORKSPACE" >/dev/null
}

trap restore_workspace EXIT

echo "=== Development Environment ==="
terraform workspace select dev >/dev/null
DEV_BUCKET=$(terraform output -raw bucket_id)

echo "Workspace: $(terraform workspace show)"
echo "Bucket:    $DEV_BUCKET"
echo "Versioning:"
aws s3api get-bucket-versioning \
  --bucket "$DEV_BUCKET" \
  --no-cli-pager

echo "Tags:"
aws s3api get-bucket-tagging \
  --bucket "$DEV_BUCKET" \
  --no-cli-pager

echo
echo "=== Production Environment ==="
terraform workspace select prod >/dev/null
PROD_BUCKET=$(terraform output -raw bucket_id)

echo "Workspace: $(terraform workspace show)"
echo "Bucket:    $PROD_BUCKET"
echo "Versioning:"
aws s3api get-bucket-versioning \
  --bucket "$PROD_BUCKET" \
  --no-cli-pager

echo "Tags:"
aws s3api get-bucket-tagging \
  --bucket "$PROD_BUCKET" \
  --no-cli-pager
EOF
```

Make the script executable and run it:

```bash
chmod +x compare-environments.sh
./compare-environments.sh
```

### Expected Comparison

| Setting       | Development     | Production       |
| ------------- | --------------- | ---------------- |
| Workspace     | `dev`         | `prod`         |
| Bucket suffix | `-dev-bucket` | `-prod-bucket` |
| Versioning    | Not enabled     | Enabled          |
| Owner tag     | `DevTeam`     | `PlatformTeam` |
| Cost tag      | `Development` | `Production`   |
| Backup tag    | Not set         | `Daily`        |

---

## Step 14: Create `README.md`

```bash
cat > README.md <<'EOF'
# Lab M4.02 — Terraform Variables and Parameterization

## Overview

This project deploys development and production Amazon S3 buckets from one reusable Terraform configuration. Environment-specific values are supplied through `.tfvars` files, while Terraform CLI workspaces maintain separate state files.

## Environments

- **Development:** versioning is not enabled.
- **Production:** versioning is enabled.

The exact bucket names depend on the globally unique `bucket_prefix` configured in `dev.tfvars` and `prod.tfvars`.

## Deploy Development

```bash
terraform workspace select dev
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

## Deploy Production

```bash
terraform workspace select prod
terraform plan -var-file="prod.tfvars"
terraform apply -var-file="prod.tfvars"
```

## Input Variables

- `environment`: Deployment environment (`dev`, `staging`, or `prod`)
- `bucket_prefix`: Globally unique S3 bucket-name prefix
- `enable_versioning`: Enables or disables versioning for a new bucket
- `aws_region`: AWS deployment Region
- `tags`: Additional resource tags

## Outputs

- `bucket_id`: S3 bucket name
- `bucket_arn`: S3 bucket ARN
- `bucket_region`: Deployment Region
- `versioning_enabled`: Requested versioning setting

## Security

All S3 public-access settings are blocked through the `aws_s3_bucket_public_access_block` resource.
EOF

```

---

## Step 15: Inspect the Terraform State and Outputs

Development:

```bash
terraform workspace select dev
terraform state list
terraform output
```

Production:

```bash
terraform workspace select prod
terraform state list
terraform output
```

Each workspace should contain:

```text
aws_s3_bucket.main
aws_s3_bucket_public_access_block.main
aws_s3_bucket_versioning.main
```

---

## Step 16: Take Submission Screenshots

Capture clear screenshots of the following:

1. `terraform validate` successful output.
2. Development `terraform apply` result and outputs.
3. Production `terraform apply` result and outputs.
4. AWS S3 console showing both buckets.
5. Development bucket versioning settings.
6. Production bucket versioning settings.
7. Production object versions for `test-prod.txt`.
8. Output of `./compare-environments.sh`.
9. `terraform workspace list` showing `dev` and `prod`.

Recommended screenshot directory:

```bash
mkdir -p screenshots
```

Suggested file names:

```text
screenshots/
├── 01-terraform-initialization.png
├── 02-terraform-plan.png
├── 03-terraform-deploy-dev-environment.png
├── 04-verify-dev-deployment.png
├── 05-deploy-Prod-Environment.png
├── 06-verify-prod-deployment.png
├── 07-compare-environments.png
├── 08-S3-Buckets-visible-from-console.png
```

---

## Step 17: Troubleshooting

### Issue 1: Variable Validation Error

Error:

```text
Error: Invalid value for variable
Environment must be dev, staging, or prod.
```

Cause: An unsupported environment value such as `development` was used.

Solution:

```hcl
environment = "dev"
```

Valid values are:

```text
dev
staging
prod
```

---

### Issue 2: S3 Bucket Name Conflict

Possible errors:

```text
BucketAlreadyExists
```

or:

```text
BucketAlreadyOwnedByYou
```

Cause: S3 bucket names are globally unique, or the bucket already exists outside the current Terraform state.

Solution:

1. Change `bucket_prefix` in both `.tfvars` files to a unique lowercase value.
2. Run the plan again.

Example:

```hcl
bucket_prefix = "haq-cloudbootcamp-m402"
```

If the bucket already belongs to you and should be managed by this Terraform workspace, import it instead of creating a duplicate:

```bash
terraform import \
  -var-file="dev.tfvars" \
  aws_s3_bucket.main \
  EXISTING_BUCKET_NAME
```

Only import a resource when it belongs in the currently selected workspace.

---

### Issue 3: Wrong Workspace Selected

Check the current workspace:

```bash
terraform workspace show
```

List workspaces:

```bash
terraform workspace list
```

Select the correct workspace:

```bash
terraform workspace select dev
```

or:

```bash
terraform workspace select prod
```

Always confirm the workspace before running `plan`, `apply`, or `destroy`.

---

### Issue 4: AWS Credentials Error

Check the active identity:

```bash
aws sts get-caller-identity
```

If credentials are missing, configure them:

```bash
aws configure
```

When AWS Academy, AWS SSO, or temporary credentials are used, refresh the session before retrying.

---

### Issue 5: Versioning Cannot Be Returned to Never-Enabled State

Once S3 versioning has been enabled, it cannot be changed back to the original unversioned state. It can only be suspended.

For this lab, `dev` and `prod` use separate buckets and separate workspace states, so the development bucket begins unversioned and the production bucket begins versioned.

---

### Issue 6: Destroy Fails Because the Bucket Is Not Empty

An S3 bucket must be empty before Terraform can delete it.

For the development bucket:

```bash
terraform workspace select dev
DEV_BUCKET=$(terraform output -raw bucket_id)
aws s3 rm "s3://$DEV_BUCKET" --recursive
```

For the versioned production bucket, remove all object versions and delete markers from the S3 console before running `terraform destroy`, or use an approved version-cleanup procedure.

---

## Step 18: Optional Cleanup

> Perform cleanup only after collecting all required screenshots and confirming that the resources are no longer needed.

Destroy development:

```bash
terraform workspace select dev
terraform destroy -var-file="dev.tfvars"
```

Destroy production:

```bash
terraform workspace select prod
terraform destroy -var-file="prod.tfvars"
```

List remaining workspaces:

```bash
terraform workspace list
```

After both states are empty, switch to the default workspace and remove the lab workspaces:

```bash
terraform workspace select default
terraform workspace delete dev
terraform workspace delete prod
```

---

## Step 19: Review and Commit the Submission

Format and validate one final time:

```bash
terraform fmt -recursive
terraform validate
```

Review repository status:

```bash
git status
```

Add the submission files:

```bash
git add \
  .gitignore \
  .terraform.lock.hcl \
  README.md \
  command-flow.md \
  compare-environments.sh \
  dev.tfvars \
  main.tf \
  outputs.tf \
  prod.tfvars \
  variables.tf \
  screenshots/
```

Commit the work:

```bash
git commit -m "Complete Lab M4.02 Terraform variables deployment"
```

Review the commit:

```bash
git log --oneline -1
```

---

## Final Validation Checklist

- [ ] Terraform initializes successfully.
- [ ] `terraform fmt -check -recursive` passes.
- [ ] `terraform validate` passes.
- [ ] `dev` and `prod` workspaces exist.
- [ ] Development bucket is created from `dev.tfvars`.
- [ ] Production bucket is created from `prod.tfvars`.
- [ ] Public access is blocked on both buckets.
- [ ] Development versioning is not enabled.
- [ ] Production versioning is enabled.
- [ ] Two versions of `test-prod.txt` are visible.
- [ ] Environment tags are correct.
- [ ] Required screenshots are stored in `screenshots/`.
- [ ] Terraform state files are not committed.
- [ ] `.terraform.lock.hcl` is committed.
- [ ] All required files are committed to Git.
