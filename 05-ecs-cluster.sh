#!/bin/bash

# Step 5: ECS Cluster
# This script creates ECS cluster with Fargate

set -e

# Load configuration and resources
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/.resources.sh" 2>/dev/null || true

print_info "Starting Step 5: ECS Cluster Setup"
print_info "==================================="

# Create ECS Cluster
print_info "Creating ECS Cluster: $ECS_CLUSTER_NAME"
CLUSTER_ARN=$(aws_cmd ecs create-cluster \
    --cluster-name "$ECS_CLUSTER_NAME" \
    --capacity-providers FARGATE FARGATE_SPOT \
    --default-capacity-provider-strategy capacityProvider=FARGATE,weight=1 \
    --settings name=containerInsights,value=enabled \
    --tags key=Name,value="$ECS_CLUSTER_NAME" \
           key=Project,value="$TAG_PROJECT" \
           key=ManagedBy,value="$TAG_MANAGED_BY" \
           key=Environment,value="$TAG_ENVIRONMENT" \
    --query 'cluster.clusterArn' \
    --output text)

print_success "ECS Cluster created: $CLUSTER_ARN"

# Save cluster information to resource file
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat >> "$RESOURCE_FILE" <<EOF

# Auto-generated resource IDs from Step 5: ECS Cluster
export CLUSTER_ARN="$CLUSTER_ARN"
export CLUSTER_NAME="$ECS_CLUSTER_NAME"
EOF

print_success "Step 5 completed successfully!"
print_info ""
print_info "Summary:"
print_info "  Cluster Name: $ECS_CLUSTER_NAME"
print_info "  Cluster ARN: $CLUSTER_ARN"
print_info "  Capacity Providers: FARGATE, FARGATE_SPOT"
print_info "  Container Insights: Enabled"

