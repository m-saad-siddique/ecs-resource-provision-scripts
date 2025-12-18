#!/bin/bash

# Step 9: ECS Services
# This script creates ECS services for frontend and backend

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 9: ECS Services Setup"
print_info "==================================="

# Create Frontend ECS Service
print_info "Creating Frontend ECS Service"
FRONTEND_SERVICE_ARN=$(aws_cmd ecs create-service \
    --cluster "$CLUSTER_NAME" \
    --service-name "${PROJECT_NAME}-frontend-service" \
    --task-definition "${PROJECT_NAME}-frontend-task" \
    --desired-count "$FRONTEND_DESIRED_COUNT" \
    --launch-type FARGATE \
    --platform-version LATEST \
    --network-configuration "awsvpcConfiguration={subnets=[$PRIVATE_SUBNET_1_ID,$PRIVATE_SUBNET_2_ID],securityGroups=[$ECS_SG_ID],assignPublicIp=DISABLED}" \
    --load-balancers "targetGroupArn=$FRONTEND_TG_ARN,containerName=frontend,containerPort=80" \
    --deployment-configuration "deploymentCircuitBreaker={enable=true,rollback=true},maximumPercent=200,minimumHealthyPercent=100" \
    --enable-execute-command \
    --tags key=Name,value="${PROJECT_NAME}-frontend-service" \
           key=Project,value="$TAG_PROJECT" \
           key=ManagedBy,value="$TAG_MANAGED_BY" \
           key=Environment,value="$TAG_ENVIRONMENT" \
    --query 'service.serviceArn' \
    --output text)

print_success "Frontend ECS Service created: $FRONTEND_SERVICE_ARN"

# Create Backend ECS Service
print_info "Creating Backend ECS Service"
BACKEND_SERVICE_ARN=$(aws_cmd ecs create-service \
    --cluster "$CLUSTER_NAME" \
    --service-name "${PROJECT_NAME}-backend-service" \
    --task-definition "${PROJECT_NAME}-backend-task" \
    --desired-count "$BACKEND_DESIRED_COUNT" \
    --launch-type FARGATE \
    --platform-version LATEST \
    --network-configuration "awsvpcConfiguration={subnets=[$PRIVATE_SUBNET_1_ID,$PRIVATE_SUBNET_2_ID],securityGroups=[$ECS_SG_ID],assignPublicIp=DISABLED}" \
    --load-balancers "targetGroupArn=$BACKEND_TG_ARN,containerName=backend-app,containerPort=3001" \
    --deployment-configuration "deploymentCircuitBreaker={enable=true,rollback=true},maximumPercent=200,minimumHealthyPercent=100" \
    --enable-execute-command \
    --tags key=Name,value="${PROJECT_NAME}-backend-service" \
           key=Project,value="$TAG_PROJECT" \
           key=ManagedBy,value="$TAG_MANAGED_BY" \
           key=Environment,value="$TAG_ENVIRONMENT" \
    --query 'service.serviceArn' \
    --output text)

print_success "Backend ECS Service created: $BACKEND_SERVICE_ARN"

# Save service ARNs to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 9: ECS Services
export FRONTEND_SERVICE_ARN="$FRONTEND_SERVICE_ARN"
export BACKEND_SERVICE_ARN="$BACKEND_SERVICE_ARN"
EOF

print_success "Step 9 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Frontend Service: ${PROJECT_NAME}-frontend-service"
print_info "  Backend Service: ${PROJECT_NAME}-backend-service"
print_info "  Desired Count: Frontend=$FRONTEND_DESIRED_COUNT, Backend=$BACKEND_DESIRED_COUNT"
print_info ""
print_warning "Note: Services will start tasks, but they may fail if:"
print_warning "  1. Docker images are not pushed to ECR"
print_warning "  2. Parameter Store values are not set (Step 10)"
print_info ""
print_info "Monitor service status with:"
print_info "  aws ecs describe-services --cluster $CLUSTER_NAME --services ${PROJECT_NAME}-frontend-service ${PROJECT_NAME}-backend-service"


