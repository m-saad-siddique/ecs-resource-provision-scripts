#!/bin/bash

# Main deployment script that runs all steps in order
# This script executes all deployment steps sequentially

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load configuration
source "$SCRIPT_DIR/config.sh"

print_info "=========================================="
print_info "AWS ECS Infrastructure Deployment"
print_info "=========================================="
print_info ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    print_error "AWS CLI is not installed. Please install it first."
    exit 1
fi

# Note: AWS_PROFILE validation is done in config.sh when it's sourced above

# Validate configuration
if [ -z "$DB_PASSWORD" ]; then
    print_error "DB_PASSWORD is not set in config.sh. Please set it before running deployment."
    exit 1
fi

print_info "Configuration:"
print_info "  AWS Region: $AWS_REGION"
print_info "  AWS Profile: $AWS_PROFILE"
print_info "  Project Name: $PROJECT_NAME"
print_info "  VPC CIDR: $VPC_CIDR"
print_info ""

# Ask for confirmation
read -p "Do you want to proceed with the deployment? (yes/no): " -r
echo
if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    print_info "Deployment cancelled."
    exit 0
fi

# Step 1: Networking
print_info ""
print_info "=========================================="
print_info "STEP 1: Networking"
print_info "=========================================="
bash "$SCRIPT_DIR/01-networking.sh"

# Step 2: IAM Roles
print_info ""
print_info "=========================================="
print_info "STEP 2: IAM Roles"
print_info "=========================================="
bash "$SCRIPT_DIR/02-iam-roles.sh"

# Step 3: ECR Repositories
print_info ""
print_info "=========================================="
print_info "STEP 3: ECR Repositories"
print_info "=========================================="
bash "$SCRIPT_DIR/03-ecr-repositories.sh"

# Step 4: RDS Database
print_info ""
print_info "=========================================="
print_info "STEP 4: RDS Database"
print_info "=========================================="
print_warning "This step may take 10-15 minutes..."
bash "$SCRIPT_DIR/04-rds-database.sh"

# Step 5: ECS Cluster
print_info ""
print_info "=========================================="
print_info "STEP 5: ECS Cluster"
print_info "=========================================="
bash "$SCRIPT_DIR/05-ecs-cluster.sh"

# Step 6: Application Load Balancer
print_info ""
print_info "=========================================="
print_info "STEP 6: Application Load Balancer"
print_info "=========================================="
bash "$SCRIPT_DIR/06-application-load-balancer.sh"

# Step 7: CloudWatch Log Groups
print_info ""
print_info "=========================================="
print_info "STEP 7: CloudWatch Log Groups"
print_info "=========================================="
bash "$SCRIPT_DIR/07-cloudwatch-logs.sh"

# Step 8: ECS Task Definitions
print_info ""
print_info "=========================================="
print_info "STEP 8: ECS Task Definitions"
print_info "=========================================="
bash "$SCRIPT_DIR/08-ecs-task-definitions.sh"

# Step 9: ECS Services
print_info ""
print_info "=========================================="
print_info "STEP 9: ECS Services"
print_info "=========================================="
bash "$SCRIPT_DIR/09-ecs-services.sh"

# Step 10: Parameter Store
print_info ""
print_info "=========================================="
print_info "STEP 10: Parameter Store"
print_info "=========================================="
bash "$SCRIPT_DIR/10-parameter-store.sh"

# Final Summary
print_info ""
print_info "=========================================="
print_info "DEPLOYMENT COMPLETE!"
print_info "=========================================="
print_info ""

# Load final resources
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_success "All infrastructure has been deployed successfully!"
print_info ""
print_info "Key Information:"
print_info "  ALB DNS Name: $ALB_DNS_NAME"
print_info "  Application URL: http://$ALB_DNS_NAME"
print_info "  API URL: http://$ALB_DNS_NAME/api"
print_info "  Database Endpoint: $DB_ENDPOINT"
print_info ""
print_info "Next Steps:"
print_info "  1. Push Docker images to ECR repositories:"
print_info "     - Frontend: $FRONTEND_REPO_URI"
print_info "     - Backend: $BACKEND_REPO_URI"
print_info "  2. Monitor ECS services to ensure tasks are running:"
print_info "     aws ecs describe-services --cluster $CLUSTER_NAME --services ${PROJECT_NAME}-frontend-service ${PROJECT_NAME}-backend-service"
print_info "  3. Check CloudWatch logs if services fail to start:"
print_info "     - Frontend: /ecs/frontend"
print_info "     - Backend: /ecs/backend"
print_info ""
print_info "Resource IDs have been saved to: $SCRIPT_DIR/.resources.sh"
print_info ""

