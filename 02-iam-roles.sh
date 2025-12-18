#!/bin/bash

# Step 2: IAM Roles
# This script creates IAM roles for ECS task execution and task roles

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 2: IAM Roles Setup"
print_info "================================="

# Create ECS Task Execution Role
print_info "Creating ECS Task Execution Role"
TASK_EXECUTION_ROLE_ARN=$(aws_cmd iam create-role \
    --role-name "${PROJECT_NAME}-ecsTaskExecutionRole" \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {
                "Service": "ecs-tasks.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }]
    }' \
    --query 'Role.Arn' \
    --output text)

aws_cmd iam attach-role-policy \
    --role-name "${PROJECT_NAME}-ecsTaskExecutionRole" \
    --policy-arn "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"

# Create inline policy for Parameter Store access with KMS decrypt
aws_cmd iam put-role-policy \
    --role-name "${PROJECT_NAME}-ecsTaskExecutionRole" \
    --policy-name "${PROJECT_NAME}-ecsTaskExecutionSSMPolicy" \
    --policy-document "{
        \"Version\": \"2012-10-17\",
        \"Statement\": [
            {
            \"Effect\": \"Allow\",
            \"Action\": [
                \"ssm:GetParameters\",
                \"ssm:GetParameter\",
                \"ssm:GetParametersByPath\"
            ],
            \"Resource\": [
                \"arn:aws:ssm:${AWS_REGION}:*:parameter/ecs/*\"
            ]
            },
            {
                \"Effect\": \"Allow\",
                \"Action\": \"kms:Decrypt\",
                \"Resource\": \"*\",
                \"Condition\": {
                    \"StringEquals\": {
                        \"kms:ViaService\": \"ssm.${AWS_REGION}.amazonaws.com\"
                    }
                }
            }
        ]
    }"

aws_cmd iam tag-role \
    --role-name "${PROJECT_NAME}-ecsTaskExecutionRole" \
    --tags Key=Name,Value="${PROJECT_NAME}-ecsTaskExecutionRole" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "ECS Task Execution Role created: $TASK_EXECUTION_ROLE_ARN"

# Create Frontend Task Role
print_info "Creating Frontend Task Role"
FRONTEND_TASK_ROLE_ARN=$(aws_cmd iam create-role \
    --role-name "${PROJECT_NAME}-frontendTaskRole" \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {
                "Service": "ecs-tasks.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }]
    }' \
    --query 'Role.Arn' \
    --output text)

aws_cmd iam tag-role \
    --role-name "${PROJECT_NAME}-frontendTaskRole" \
    --tags Key=Name,Value="${PROJECT_NAME}-frontendTaskRole" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Frontend Task Role created: $FRONTEND_TASK_ROLE_ARN"

# Create Backend Task Role
print_info "Creating Backend Task Role"
BACKEND_TASK_ROLE_ARN=$(aws_cmd iam create-role \
    --role-name "${PROJECT_NAME}-backendTaskRole" \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {
                "Service": "ecs-tasks.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }]
    }' \
    --query 'Role.Arn' \
    --output text)

# Add CloudWatch Logs policy for backend
aws_cmd iam put-role-policy \
    --role-name "${PROJECT_NAME}-backendTaskRole" \
    --policy-name "${PROJECT_NAME}-backendTaskPolicy" \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Action": [
                "logs:CreateLogGroup",
                "logs:CreateLogStream",
                "logs:PutLogEvents"
            ],
            "Resource": "*"
        }]
    }'

aws_cmd iam tag-role \
    --role-name "${PROJECT_NAME}-backendTaskRole" \
    --tags Key=Name,Value="${PROJECT_NAME}-backendTaskRole" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Backend Task Role created: $BACKEND_TASK_ROLE_ARN"

# Save role ARNs to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 2: IAM Roles
export TASK_EXECUTION_ROLE_ARN="$TASK_EXECUTION_ROLE_ARN"
export FRONTEND_TASK_ROLE_ARN="$FRONTEND_TASK_ROLE_ARN"
export BACKEND_TASK_ROLE_ARN="$BACKEND_TASK_ROLE_ARN"
EOF

print_success "Step 2 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Task Execution Role: $TASK_EXECUTION_ROLE_ARN"
print_info "  Frontend Task Role: $FRONTEND_TASK_ROLE_ARN"
print_info "  Backend Task Role: $BACKEND_TASK_ROLE_ARN"
