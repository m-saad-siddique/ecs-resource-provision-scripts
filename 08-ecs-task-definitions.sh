#!/bin/bash

# Step 8: ECS Task Definitions
# This script creates ECS task definitions for frontend and backend

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 8: ECS Task Definitions Setup"
print_info "==========================================="

# Validate that ECR repositories exist
if [ -z "$FRONTEND_REPO_URI" ] || [ -z "$BACKEND_REPO_URI" ]; then
    print_error "ECR repository URIs not found. Please run Step 3 first."
    exit 1
fi

# Create Frontend Task Definition
print_info "Creating Frontend Task Definition"
FRONTEND_TASK_DEF_FILE=$(mktemp)
cat > "$FRONTEND_TASK_DEF_FILE" <<EOF
{
  "family": "${PROJECT_NAME}-frontend-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "${FRONTEND_CPU}",
  "memory": "${FRONTEND_MEMORY}",
  "executionRoleArn": "${TASK_EXECUTION_ROLE_ARN}",
  "taskRoleArn": "${FRONTEND_TASK_ROLE_ARN}",
  "containerDefinitions": [
    {
      "name": "frontend",
      "image": "${FRONTEND_REPO_URI}:${FRONTEND_IMAGE_TAG}",
      "essential": true,
      "portMappings": [
        {
          "containerPort": 80,
          "protocol": "tcp"
        }
      ],
      "environment": [],
      "secrets": [
        {
          "name": "NEXT_PUBLIC_API_URL",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/frontend/API_URL"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/frontend",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
EOF

FRONTEND_TASK_DEF_ARN=$(aws_cmd ecs register-task-definition \
    --cli-input-json "file://$FRONTEND_TASK_DEF_FILE" \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text)

rm -f "$FRONTEND_TASK_DEF_FILE"

print_success "Frontend Task Definition created: $FRONTEND_TASK_DEF_ARN"

# Create Backend Task Definition
print_info "Creating Backend Task Definition"
BACKEND_TASK_DEF_FILE=$(mktemp)
cat > "$BACKEND_TASK_DEF_FILE" <<EOF
{
  "family": "${PROJECT_NAME}-backend-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "${BACKEND_CPU}",
  "memory": "${BACKEND_MEMORY}",
  "executionRoleArn": "${TASK_EXECUTION_ROLE_ARN}",
  "taskRoleArn": "${BACKEND_TASK_ROLE_ARN}",
  "containerDefinitions": [
    {
      "name": "backend-app",
      "image": "${BACKEND_REPO_URI}:${BACKEND_IMAGE_TAG}",
      "essential": true,
      "portMappings": [
        {
          "containerPort": 3001,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {
          "name": "PORT",
          "value": "3001"
        }
      ],
      "secrets": [
        {
          "name": "DB_HOST",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/DB_HOST"
        },
        {
          "name": "DB_PORT",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/DB_PORT"
        },
        {
          "name": "DB_NAME",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/DB_NAME"
        },
        {
          "name": "DB_USER",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/DB_USER"
        },
        {
          "name": "DB_PASSWORD",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/DB_PASSWORD"
        },
        {
          "name": "FRONTEND_URL",
          "valueFrom": "${PARAMETER_STORE_PREFIX}/backend/FRONTEND_URL"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/backend",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
EOF

BACKEND_TASK_DEF_ARN=$(aws_cmd ecs register-task-definition \
    --cli-input-json "file://$BACKEND_TASK_DEF_FILE" \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text)

rm -f "$BACKEND_TASK_DEF_FILE"

print_success "Backend Task Definition created: $BACKEND_TASK_DEF_ARN"

# Save task definition ARNs to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 8: ECS Task Definitions
export FRONTEND_TASK_DEF_ARN="$FRONTEND_TASK_DEF_ARN"
export BACKEND_TASK_DEF_ARN="$BACKEND_TASK_DEF_ARN"
EOF

print_success "Step 8 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Frontend Task Definition: $FRONTEND_TASK_DEF_ARN"
print_info "  Backend Task Definition: $BACKEND_TASK_DEF_ARN"
print_warning "Note: Make sure Docker images are pushed to ECR before creating ECS services!"
print_warning "Note: Parameter Store values must be set (Step 10) before services can start successfully!"
