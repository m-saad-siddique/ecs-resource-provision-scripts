#!/bin/bash

# Step 10: Parameter Store
# This script creates Parameter Store parameters for application configuration

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 10: Parameter Store Setup"
print_info "========================================"

# Validate required resources
if [ -z "$DB_ENDPOINT" ]; then
    print_error "DB_ENDPOINT not found. Please run Step 4 first."
    exit 1
fi

if [ -z "$ALB_DNS_NAME" ]; then
    print_error "ALB_DNS_NAME not found. Please run Step 6 first."
    exit 1
fi

# Backend Parameters
print_info "Creating Backend Parameters in Parameter Store"

# DB_HOST
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/DB_HOST" \
    --value "$DB_ENDPOINT" \
    --type "SecureString" \
    --description "RDS database host endpoint (SecureString)" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/DB_HOST" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/DB_HOST"

# DB_PORT
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/DB_PORT" \
    --value "$DB_PORT" \
    --type "SecureString" \
    --description "RDS database port (SecureString)" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/DB_PORT" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/DB_PORT"

# DB_NAME
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/DB_NAME" \
    --value "$DB_NAME" \
    --type "SecureString" \
    --description "RDS database name (SecureString)" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/DB_NAME" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/DB_NAME"

# DB_USER (SecureString)
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/DB_USER" \
    --value "$DB_USERNAME" \
    --type "SecureString" \
    --description "RDS database username" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/DB_USER" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/DB_USER (SecureString)"

# DB_PASSWORD (SecureString)
if [ -z "$DB_PASSWORD" ]; then
    print_error "DB_PASSWORD is not set in config.sh. Please set it before running this script."
    exit 1
fi

aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/DB_PASSWORD" \
    --value "$DB_PASSWORD" \
    --type "SecureString" \
    --description "RDS database password" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/DB_PASSWORD" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/DB_PASSWORD (SecureString)"

# FRONTEND_URL
FRONTEND_URL="http://${ALB_DNS_NAME}"
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/backend/FRONTEND_URL" \
    --value "$FRONTEND_URL" \
    --type "SecureString" \
    --description "Frontend application URL (SecureString)" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/backend/FRONTEND_URL" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/backend/FRONTEND_URL"

# Frontend Parameters
print_info "Creating Frontend Parameters in Parameter Store"

# API_URL
API_URL="http://${ALB_DNS_NAME}/api"
aws_cmd ssm put-parameter \
    --name "${PARAMETER_STORE_PREFIX}/frontend/API_URL" \
    --value "$API_URL" \
    --type "SecureString" \
    --description "Backend API URL for frontend (SecureString)" \
    --overwrite > /dev/null

aws_cmd ssm add-tags-to-resource \
    --resource-type "Parameter" \
    --resource-id "${PARAMETER_STORE_PREFIX}/frontend/API_URL" \
    --tags Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "Created: ${PARAMETER_STORE_PREFIX}/frontend/API_URL"

print_success "Step 10 completed successfully!"
print_info ""
print_info "Summary of Parameters Created:"
print_info ""
print_info "Backend Parameters:"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/DB_HOST = $DB_ENDPOINT"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/DB_PORT = $DB_PORT"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/DB_NAME = $DB_NAME"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/DB_USER = $DB_USERNAME (SecureString)"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/DB_PASSWORD = *** (SecureString)"
print_info "  ${PARAMETER_STORE_PREFIX}/backend/FRONTEND_URL = $FRONTEND_URL"
print_info ""
print_info "Frontend Parameters:"
print_info "  ${PARAMETER_STORE_PREFIX}/frontend/API_URL = $API_URL"
print_info ""
print_info "Your ECS services should now be able to start successfully!"
print_info "Monitor services with:"
print_info "  aws ecs describe-services --cluster $CLUSTER_NAME --services ${PROJECT_NAME}-frontend-service ${PROJECT_NAME}-backend-service"

