#!/bin/bash

# Step 1: Networking (VPC, Subnets, NAT, Security Groups)
# This script creates the VPC, subnets, NAT gateways, route tables, and security groups

set -e

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

print_info "Starting Step 1: Networking Setup"
print_info "=================================="

# Validate configuration
if [ -z "$DB_PASSWORD" ]; then
    print_error "DB_PASSWORD is not set in config.sh. Please set it before running this script."
    exit 1
fi

# Create VPC
print_info "Creating VPC: $VPC_CIDR"
VPC_ID=$(aws_cmd ec2 create-vpc \
    --cidr-block "$VPC_CIDR" \
    --query 'Vpc.VpcId' \
    --output text)

aws_cmd ec2 modify-vpc-attribute \
    --vpc-id "$VPC_ID" \
    --enable-dns-hostnames

aws_cmd ec2 modify-vpc-attribute \
    --vpc-id "$VPC_ID" \
    --enable-dns-support

aws_cmd ec2 create-tags \
    --resources "$VPC_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-vpc" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "VPC created: $VPC_ID"

# Create Internet Gateway
print_info "Creating Internet Gateway"
IGW_ID=$(aws_cmd ec2 create-internet-gateway \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

aws_cmd ec2 attach-internet-gateway \
    --internet-gateway-id "$IGW_ID" \
    --vpc-id "$VPC_ID"

aws_cmd ec2 create-tags \
    --resources "$IGW_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-igw" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Internet Gateway created: $IGW_ID"

# Create Public Subnets
print_info "Creating Public Subnets"
PUBLIC_SUBNET_1_ID=$(aws_cmd ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block "10.0.1.0/24" \
    --availability-zone "$AZ_1" \
    --query 'Subnet.SubnetId' \
    --output text)

PUBLIC_SUBNET_2_ID=$(aws_cmd ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block "10.0.3.0/24" \
    --availability-zone "$AZ_2" \
    --query 'Subnet.SubnetId' \
    --output text)

aws_cmd ec2 modify-subnet-attribute \
    --subnet-id "$PUBLIC_SUBNET_1_ID" \
    --map-public-ip-on-launch

aws_cmd ec2 modify-subnet-attribute \
    --subnet-id "$PUBLIC_SUBNET_2_ID" \
    --map-public-ip-on-launch

aws_cmd ec2 create-tags \
    --resources "$PUBLIC_SUBNET_1_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-public-subnet-1" \
           Key=Type,Value=public \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

aws_cmd ec2 create-tags \
    --resources "$PUBLIC_SUBNET_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-public-subnet-2" \
           Key=Type,Value=public \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Public Subnets created: $PUBLIC_SUBNET_1_ID, $PUBLIC_SUBNET_2_ID"

# Create Private Subnets
print_info "Creating Private Subnets"
PRIVATE_SUBNET_1_ID=$(aws_cmd ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block "10.0.2.0/24" \
    --availability-zone "$AZ_1" \
    --query 'Subnet.SubnetId' \
    --output text)

PRIVATE_SUBNET_2_ID=$(aws_cmd ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block "10.0.4.0/24" \
    --availability-zone "$AZ_2" \
    --query 'Subnet.SubnetId' \
    --output text)

aws_cmd ec2 create-tags \
    --resources "$PRIVATE_SUBNET_1_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-private-subnet-1" \
           Key=Type,Value=private \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

aws_cmd ec2 create-tags \
    --resources "$PRIVATE_SUBNET_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-private-subnet-2" \
           Key=Type,Value=private \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Private Subnets created: $PRIVATE_SUBNET_1_ID, $PRIVATE_SUBNET_2_ID"

# Allocate Elastic IPs for NAT Gateways
print_info "Allocating Elastic IPs for NAT Gateways"
EIP_1_ID=$(aws_cmd ec2 allocate-address \
    --domain vpc \
    --query 'AllocationId' \
    --output text)

EIP_2_ID=$(aws_cmd ec2 allocate-address \
    --domain vpc \
    --query 'AllocationId' \
    --output text)

aws_cmd ec2 create-tags \
    --resources "$EIP_1_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-nat-eip-1" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

aws_cmd ec2 create-tags \
    --resources "$EIP_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-nat-eip-2" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Elastic IPs allocated: $EIP_1_ID, $EIP_2_ID"

# Create NAT Gateways
print_info "Creating NAT Gateways"
NAT_GW_1_ID=$(aws_cmd ec2 create-nat-gateway \
    --subnet-id "$PUBLIC_SUBNET_1_ID" \
    --allocation-id "$EIP_1_ID" \
    --query 'NatGateway.NatGatewayId' \
    --output text)

NAT_GW_2_ID=$(aws_cmd ec2 create-nat-gateway \
    --subnet-id "$PUBLIC_SUBNET_2_ID" \
    --allocation-id "$EIP_2_ID" \
    --query 'NatGateway.NatGatewayId' \
    --output text)

aws_cmd ec2 create-tags \
    --resources "$NAT_GW_1_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-nat-gateway-1" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

aws_cmd ec2 create-tags \
    --resources "$NAT_GW_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-nat-gateway-2" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_info "Waiting for NAT Gateways to become available (this may take a few minutes)..."
aws_cmd ec2 wait nat-gateway-available --nat-gateway-ids "$NAT_GW_1_ID" "$NAT_GW_2_ID"

print_success "NAT Gateways created: $NAT_GW_1_ID, $NAT_GW_2_ID"

# Create Public Route Table
print_info "Creating Public Route Table"
PUBLIC_RT_ID=$(aws_cmd ec2 create-route-table \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)

aws_cmd ec2 create-route \
    --route-table-id "$PUBLIC_RT_ID" \
    --destination-cidr-block "0.0.0.0/0" \
    --gateway-id "$IGW_ID"

aws_cmd ec2 associate-route-table \
    --subnet-id "$PUBLIC_SUBNET_1_ID" \
    --route-table-id "$PUBLIC_RT_ID"

aws_cmd ec2 associate-route-table \
    --subnet-id "$PUBLIC_SUBNET_2_ID" \
    --route-table-id "$PUBLIC_RT_ID"

aws_cmd ec2 create-tags \
    --resources "$PUBLIC_RT_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-public-rt" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Public Route Table created: $PUBLIC_RT_ID"

# Create Private Route Tables
print_info "Creating Private Route Tables"
PRIVATE_RT_1_ID=$(aws_cmd ec2 create-route-table \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)

PRIVATE_RT_2_ID=$(aws_cmd ec2 create-route-table \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)

aws_cmd ec2 create-route \
    --route-table-id "$PRIVATE_RT_1_ID" \
    --destination-cidr-block "0.0.0.0/0" \
    --nat-gateway-id "$NAT_GW_1_ID"

aws_cmd ec2 create-route \
    --route-table-id "$PRIVATE_RT_2_ID" \
    --destination-cidr-block "0.0.0.0/0" \
    --nat-gateway-id "$NAT_GW_2_ID"

aws_cmd ec2 associate-route-table \
    --subnet-id "$PRIVATE_SUBNET_1_ID" \
    --route-table-id "$PRIVATE_RT_1_ID"

aws_cmd ec2 associate-route-table \
    --subnet-id "$PRIVATE_SUBNET_2_ID" \
    --route-table-id "$PRIVATE_RT_2_ID"

aws_cmd ec2 create-tags \
    --resources "$PRIVATE_RT_1_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-private-rt-1" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

aws_cmd ec2 create-tags \
    --resources "$PRIVATE_RT_2_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-private-rt-2" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "Private Route Tables created: $PRIVATE_RT_1_ID, $PRIVATE_RT_2_ID"

# Create Security Groups
print_info "Creating Security Groups"

# ALB Security Group
ALB_SG_ID=$(aws_cmd ec2 create-security-group \
    --group-name "${PROJECT_NAME}-alb-sg" \
    --description "Security group for Application Load Balancer" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

aws_cmd ec2 authorize-security-group-ingress \
    --group-id "$ALB_SG_ID" \
    --protocol tcp \
    --port 80 \
    --cidr "0.0.0.0/0"

aws_cmd ec2 authorize-security-group-ingress \
    --group-id "$ALB_SG_ID" \
    --protocol tcp \
    --port 443 \
    --cidr "0.0.0.0/0"

aws_cmd ec2 create-tags \
    --resources "$ALB_SG_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-alb-sg" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "ALB Security Group created: $ALB_SG_ID"

# ECS Security Group
ECS_SG_ID=$(aws_cmd ec2 create-security-group \
    --group-name "${PROJECT_NAME}-ecs-sg" \
    --description "Security group for ECS tasks" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

aws_cmd ec2 authorize-security-group-ingress \
    --group-id "$ECS_SG_ID" \
    --protocol tcp \
    --port 80 \
    --source-group "$ALB_SG_ID"

aws_cmd ec2 authorize-security-group-ingress \
    --group-id "$ECS_SG_ID" \
    --protocol tcp \
    --port 3001 \
    --source-group "$ALB_SG_ID"

aws_cmd ec2 create-tags \
    --resources "$ECS_SG_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-ecs-sg" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "ECS Security Group created: $ECS_SG_ID"

# RDS Security Group
RDS_SG_ID=$(aws_cmd ec2 create-security-group \
    --group-name "${PROJECT_NAME}-rds-sg" \
    --description "Security group for RDS database" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

aws_cmd ec2 authorize-security-group-ingress \
    --group-id "$RDS_SG_ID" \
    --protocol tcp \
    --port 5432 \
    --source-group "$ECS_SG_ID"

aws_cmd ec2 create-tags \
    --resources "$RDS_SG_ID" \
    --tags Key=Name,Value="${PROJECT_NAME}-rds-sg" \
           Key=Project,Value="$TAG_PROJECT" \
           Key=ManagedBy,Value="$TAG_MANAGED_BY" \
           Key=Environment,Value="$TAG_ENVIRONMENT"

print_success "RDS Security Group created: $RDS_SG_ID"

# Save resource IDs to file for use in subsequent scripts
RESOURCE_FILE="$SCRIPT_DIR/.resources.sh"
cat > "$RESOURCE_FILE" <<EOF
# Auto-generated resource IDs from Step 1: Networking
export VPC_ID="$VPC_ID"
export IGW_ID="$IGW_ID"
export PUBLIC_SUBNET_1_ID="$PUBLIC_SUBNET_1_ID"
export PUBLIC_SUBNET_2_ID="$PUBLIC_SUBNET_2_ID"
export PRIVATE_SUBNET_1_ID="$PRIVATE_SUBNET_1_ID"
export PRIVATE_SUBNET_2_ID="$PRIVATE_SUBNET_2_ID"
export NAT_GW_1_ID="$NAT_GW_1_ID"
export NAT_GW_2_ID="$NAT_GW_2_ID"
export EIP_1_ID="$EIP_1_ID"
export EIP_2_ID="$EIP_2_ID"
export PUBLIC_RT_ID="$PUBLIC_RT_ID"
export PRIVATE_RT_1_ID="$PRIVATE_RT_1_ID"
export PRIVATE_RT_2_ID="$PRIVATE_RT_2_ID"
export ALB_SG_ID="$ALB_SG_ID"
export ECS_SG_ID="$ECS_SG_ID"
export RDS_SG_ID="$RDS_SG_ID"
EOF

print_success "Step 1 completed successfully!"
print_info "Resource IDs saved to: $RESOURCE_FILE"
print_info ""
print_info "Summary:"
print_info "  VPC ID: $VPC_ID"
print_info "  Public Subnets: $PUBLIC_SUBNET_1_ID, $PUBLIC_SUBNET_2_ID"
print_info "  Private Subnets: $PRIVATE_SUBNET_1_ID, $PRIVATE_SUBNET_2_ID"
print_info "  NAT Gateways: $NAT_GW_1_ID, $NAT_GW_2_ID"
print_info "  Security Groups: ALB=$ALB_SG_ID, ECS=$ECS_SG_ID, RDS=$RDS_SG_ID"

