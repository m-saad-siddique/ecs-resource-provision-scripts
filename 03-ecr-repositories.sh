#!/bin/bash

# Step 3: ECR Repositories
# This script creates ECR repositories for frontend and backend

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 3: ECR Repositories Setup"
print_info "======================================="

# Create Frontend ECR Repository
print_info "Creating Frontend ECR Repository: $FRONTEND_ECR_REPO"
FRONTEND_REPO_URI=$(aws_cmd ecr create-repository \
    --repository-name "$FRONTEND_ECR_REPO" \
    --image-scanning-configuration scanOnPush=true \
    --encryption-configuration encryptionType=AES256 \
    --image-tag-mutability MUTABLE \
    --query 'repository.repositoryUri' \
    --output text)

aws_cmd ecr put-lifecycle-policy \
    --repository-name "$FRONTEND_ECR_REPO" \
    --lifecycle-policy-text '{
        "rules": [{
            "rulePriority": 1,
            "description": "Keep last 10 images",
            "selection": {
                "tagStatus": "any",
                "countType": "imageCountMoreThan",
                "countNumber": 10
            },
            "action": {
                "type": "expire"
            }
        }]
    }'

aws_cmd ecr tag-resource \
    --resource-arn "arn:aws:ecr:${AWS_REGION}:${AWS_ACCOUNT_ID}:repository/${FRONTEND_ECR_REPO}" \
    --tags Key=Name,Value="$FRONTEND_ECR_REPO" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Frontend ECR Repository created: $FRONTEND_REPO_URI"

# Create Backend ECR Repository
print_info "Creating Backend ECR Repository: $BACKEND_ECR_REPO"
BACKEND_REPO_URI=$(aws_cmd ecr create-repository \
    --repository-name "$BACKEND_ECR_REPO" \
    --image-scanning-configuration scanOnPush=true \
    --encryption-configuration encryptionType=AES256 \
    --image-tag-mutability MUTABLE \
    --query 'repository.repositoryUri' \
    --output text)

aws_cmd ecr put-lifecycle-policy \
    --repository-name "$BACKEND_ECR_REPO" \
    --lifecycle-policy-text '{
        "rules": [{
            "rulePriority": 1,
            "description": "Keep last 10 images",
            "selection": {
                "tagStatus": "any",
                "countType": "imageCountMoreThan",
                "countNumber": 10
            },
            "action": {
                "type": "expire"
            }
        }]
    }'

aws_cmd ecr tag-resource \
    --resource-arn "arn:aws:ecr:${AWS_REGION}:${AWS_ACCOUNT_ID}:repository/${BACKEND_ECR_REPO}" \
    --tags Key=Name,Value="$BACKEND_ECR_REPO" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Backend ECR Repository created: $BACKEND_REPO_URI"

# Save repository URIs to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 3: ECR Repositories
export FRONTEND_REPO_URI="$FRONTEND_REPO_URI"
export BACKEND_REPO_URI="$BACKEND_REPO_URI"
EOF

print_success "Step 3 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Frontend Repository: $FRONTEND_REPO_URI"
print_info "  Backend Repository: $BACKEND_REPO_URI"
print_info ""
print_warning "Note: You need to push Docker images to these repositories before creating ECS services."
print_info "  To push images, use:"
print_info "    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $FRONTEND_REPO_URI"
print_info "    docker tag <your-image> $FRONTEND_REPO_URI:$FRONTEND_IMAGE_TAG"
print_info "    docker push $FRONTEND_REPO_URI:$FRONTEND_IMAGE_TAG"

