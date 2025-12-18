#!/bin/bash

# Step 4: RDS Database
# This script creates RDS PostgreSQL database

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 4: RDS Database Setup"
print_info "===================================="

# Validate configuration
if [ -z "$DB_PASSWORD" ]; then
    print_error "DB_PASSWORD is not set in config.sh. Please set it before running this script."
    exit 1
fi

if [ ${#DB_PASSWORD} -lt 8 ]; then
    print_error "DB_PASSWORD must be at least 8 characters long."
    exit 1
fi

# Create DB Subnet Group
print_info "Creating DB Subnet Group"
aws_cmd rds create-db-subnet-group \
    --db-subnet-group-name "${PROJECT_NAME}-db-subnet-group" \
    --db-subnet-group-description "DB subnet group for ${PROJECT_NAME}" \
    --subnet-ids "$PRIVATE_SUBNET_1_ID" "$PRIVATE_SUBNET_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-db-subnet-group" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" > /dev/null

print_success "DB Subnet Group created"

# Create RDS Instance
print_info "Creating RDS PostgreSQL Instance (this may take 10-15 minutes)..."
DB_INSTANCE_ID=$(aws_cmd rds create-db-instance \
    --db-instance-identifier "${PROJECT_NAME}-db" \
    --db-instance-class "$DB_INSTANCE_CLASS" \
    --engine postgres \
    --engine-version "$DB_ENGINE_VERSION" \
    --allocated-storage "$DB_ALLOCATED_STORAGE" \
    --storage-type gp3 \
    --storage-encrypted \
    --db-name "$DB_NAME" \
    --master-username "$DB_USERNAME" \
    --master-user-password "$DB_PASSWORD" \
    --db-subnet-group-name "${PROJECT_NAME}-db-subnet-group" \
    --vpc-security-group-ids "$RDS_SG_ID" \
    --backup-retention-period 7 \
    --preferred-backup-window "03:00-04:00" \
    --preferred-maintenance-window "mon:04:00-mon:05:00" \
    --no-publicly-accessible \
    --no-multi-az \
    --enable-cloudwatch-logs-exports postgresql \
    --tags Key=Name,Value="${PROJECT_NAME}-db" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT" \
    --query 'DBInstance.DBInstanceIdentifier' \
    --output text)

print_info "Waiting for RDS instance to become available (this may take 10-15 minutes)..."
aws_cmd rds wait db-instance-available --db-instance-identifier "$DB_INSTANCE_ID"

# Get RDS endpoint
DB_ENDPOINT=$(aws_cmd rds describe-db-instances \
    --db-instance-identifier "$DB_INSTANCE_ID" \
    --query 'DBInstances[0].Endpoint.Address' \
    --output text)

DB_PORT=$(aws_cmd rds describe-db-instances \
    --db-instance-identifier "$DB_INSTANCE_ID" \
    --query 'DBInstances[0].Endpoint.Port' \
    --output text)

print_success "RDS Database created successfully!"
print_success "  Instance ID: $DB_INSTANCE_ID"
print_success "  Endpoint: $DB_ENDPOINT"
print_success "  Port: $DB_PORT"

# Save database information to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 4: RDS Database
export DB_INSTANCE_ID="$DB_INSTANCE_ID"
export DB_ENDPOINT="$DB_ENDPOINT"
export DB_PORT="$DB_PORT"
EOF

print_success "Step 4 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Database Instance: $DB_INSTANCE_ID"
print_info "  Database Endpoint: $DB_ENDPOINT"
print_info "  Database Port: $DB_PORT"
print_info "  Database Name: $DB_NAME"
print_info "  Database Username: $DB_USERNAME"
print_warning "IMPORTANT: Save the database endpoint - you'll need it for Parameter Store in Step 10!"

