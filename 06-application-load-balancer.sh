#!/bin/bash

# Step 6: Application Load Balancer
# This script creates ALB, target groups, and listener rules

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 6: Application Load Balancer Setup"
print_info "================================================="

# Create Application Load Balancer
print_info "Creating Application Load Balancer: $ALB_NAME"
ALB_ARN=$(aws_cmd elbv2 create-load-balancer \
    --name "$ALB_NAME" \
    --subnets "$PUBLIC_SUBNET_1_ID" "$PUBLIC_SUBNET_2_ID" \
    --security-groups "$ALB_SG_ID" \
    --scheme internet-facing \
    --type application \
    --ip-address-type ipv4 \
    --tags Key=Name,Value="$ALB_NAME" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text)

print_info "Waiting for ALB to become active..."
aws_cmd elbv2 wait load-balancer-available --load-balancer-arns "$ALB_ARN"

# Get ALB DNS name
ALB_DNS_NAME=$(aws_cmd elbv2 describe-load-balancers \
    --load-balancer-arns "$ALB_ARN" \
    --query 'LoadBalancers[0].DNSName' \
    --output text)

print_success "ALB created: $ALB_DNS_NAME"

# Create Frontend Target Group
print_info "Creating Frontend Target Group"
FRONTEND_TG_ARN=$(aws_cmd elbv2 create-target-group \
    --name "${PROJECT_NAME}-frontend-tg" \
    --protocol HTTP \
    --port 80 \
    --vpc-id "$VPC_ID" \
    --target-type ip \
    --health-check-protocol HTTP \
    --health-check-path "/" \
    --health-check-interval-seconds 30 \
    --health-check-timeout-seconds 5 \
    --healthy-threshold-count 2 \
    --unhealthy-threshold-count 2 \
    --matcher HttpCode=200 \
    --tags Key=Name,Value="${PROJECT_NAME}-frontend-tg" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text)

# Set deregistration delay for frontend target group
aws_cmd elbv2 modify-target-group-attributes \
    --target-group-arn "$FRONTEND_TG_ARN" \
    --attributes Key=deregistration_delay.timeout_seconds,Value=30 > /dev/null

print_success "Frontend Target Group created: $FRONTEND_TG_ARN"

# Create Backend Target Group
print_info "Creating Backend Target Group"
BACKEND_TG_ARN=$(aws_cmd elbv2 create-target-group \
    --name "${PROJECT_NAME}-backend-tg" \
    --protocol HTTP \
    --port 3001 \
    --vpc-id "$VPC_ID" \
    --target-type ip \
    --health-check-protocol HTTP \
    --health-check-path "/api/health" \
    --health-check-interval-seconds 30 \
    --health-check-timeout-seconds 5 \
    --healthy-threshold-count 2 \
    --unhealthy-threshold-count 2 \
    --matcher HttpCode=200 \
    --tags Key=Name,Value="${PROJECT_NAME}-backend-tg" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text)

# Set deregistration delay for backend target group
aws_cmd elbv2 modify-target-group-attributes \
    --target-group-arn "$BACKEND_TG_ARN" \
    --attributes Key=deregistration_delay.timeout_seconds,Value=30 > /dev/null

print_success "Backend Target Group created: $BACKEND_TG_ARN"

# Create HTTP Listener (default action: forward to frontend)
print_info "Creating HTTP Listener"
HTTP_LISTENER_ARN=$(aws_cmd elbv2 create-listener \
    --load-balancer-arn "$ALB_ARN" \
    --protocol HTTP \
    --port 80 \
    --default-actions Type=forward,TargetGroupArn="$FRONTEND_TG_ARN" \
    --tags Key=Name,Value="${PROJECT_NAME}-alb-http-listener" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" \
    --query 'Listeners[0].ListenerArn' \
    --output text)

print_success "HTTP Listener created: $HTTP_LISTENER_ARN"

# Create Listener Rule for Backend API
print_info "Creating Listener Rule for Backend API (/api/*)"
aws_cmd elbv2 create-rule \
    --listener-arn "$HTTP_LISTENER_ARN" \
    --priority 100 \
    --conditions Field=path-pattern,Values="/api/*" \
    --actions Type=forward,TargetGroupArn="$BACKEND_TG_ARN" \
    --tags Key=Name,Value="${PROJECT_NAME}-backend-listener-rule-http" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Backend API Listener Rule created"

# Save ALB information to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 6: Application Load Balancer
export ALB_ARN="$ALB_ARN"
export ALB_DNS_NAME="$ALB_DNS_NAME"
export FRONTEND_TG_ARN="$FRONTEND_TG_ARN"
export BACKEND_TG_ARN="$BACKEND_TG_ARN"
export HTTP_LISTENER_ARN="$HTTP_LISTENER_ARN"
EOF

print_success "Step 6 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  ALB DNS Name: $ALB_DNS_NAME"
print_info "  ALB ARN: $ALB_ARN"
print_info "  Frontend Target Group: $FRONTEND_TG_ARN"
print_info "  Backend Target Group: $BACKEND_TG_ARN"
print_warning "IMPORTANT: Save the ALB DNS name - you'll need it for Parameter Store in Step 10!"
print_info "  ALB URL: http://$ALB_DNS_NAME"
