#!/bin/bash

# Step 7: CloudWatch Log Groups
# This script creates CloudWatch log groups for ECS services

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 7: CloudWatch Log Groups Setup"
print_info "============================================"

# Create Frontend Log Group
print_info "Creating CloudWatch Log Group: /ecs/frontend"
aws_cmd logs create-log-group \
    --log-group-name "/ecs/frontend" \
    --tags Project="$TAG_PROJECT",ManagedBy="$TAG_MANAGED_BY",Environment="$TAG_ENVIRONMENT" > /dev/null

aws_cmd logs put-retention-policy \
    --log-group-name "/ecs/frontend" \
    --retention-in-days "$LOG_RETENTION_DAYS"

print_success "Frontend Log Group created: /ecs/frontend"

# Create Backend Log Group
print_info "Creating CloudWatch Log Group: /ecs/backend"
aws_cmd logs create-log-group \
    --log-group-name "/ecs/backend" \
    --tags Project="$TAG_PROJECT",ManagedBy="$TAG_MANAGED_BY",Environment="$TAG_ENVIRONMENT" > /dev/null

aws_cmd logs put-retention-policy \
    --log-group-name "/ecs/backend" \
    --retention-in-days "$LOG_RETENTION_DAYS"

print_success "Backend Log Group created: /ecs/backend"

print_success "Step 7 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Frontend Log Group: /ecs/frontend (retention: $LOG_RETENTION_DAYS days)"
print_info "  Backend Log Group: /ecs/backend (retention: $LOG_RETENTION_DAYS days)"
print_warning "Note: These log groups must exist before creating ECS services!"

