#!/bin/bash

# Configuration file for AWS ECS Infrastructure Deployment Scripts
# Edit these values according to your requirements

# AWS Configuration
export AWS_REGION="us-east-1"
export AWS_PROFILE="temp_resources"  # REQUIRED: AWS CLI profile name (e.g., temp_resources)

# Project Configuration
export PROJECT_NAME="ecs-production"
export ENVIRONMENT="production"

# VPC Configuration
export VPC_CIDR="10.0.0.0/16"
export AZ_1="us-east-1a"
export AZ_2="us-east-1b"

# Subnet Configuration (automatically calculated from VPC_CIDR)
# Public Subnet 1: 10.0.1.0/24 (AZ-A)
# Public Subnet 2: 10.0.3.0/24 (AZ-B)
# Private Subnet 1: 10.0.2.0/24 (AZ-A)
# Private Subnet 2: 10.0.4.0/24 (AZ-B)

# RDS Configuration
export DB_INSTANCE_CLASS="db.t3.micro"
export DB_ENGINE_VERSION="17.6"  # Valid PostgreSQL version (16.4 doesn't exist, using 16.1)
export DB_ALLOCATED_STORAGE="20"
export DB_NAME="fileanalyzer"
export DB_USERNAME="postgres"
export DB_PASSWORD="postgres1!"  # MUST BE SET - Use a strong password!

# ECS Configuration
export ECS_CLUSTER_NAME="ecs-production-cluster"
export FRONTEND_DESIRED_COUNT="2"
export BACKEND_DESIRED_COUNT="2"
export FRONTEND_CPU="512"      # 0.5 vCPU
export FRONTEND_MEMORY="1024"   # 1 GB
export BACKEND_CPU="1024"       # 1 vCPU
export BACKEND_MEMORY="2048"    # 2 GB

# ECR Configuration
export FRONTEND_ECR_REPO="frontend-repo"
export BACKEND_ECR_REPO="backend-repo"
export FRONTEND_IMAGE_TAG="latest"
export BACKEND_IMAGE_TAG="latest"

# ALB Configuration
export ALB_NAME="ecs-alb"
export ENABLE_DELETION_PROTECTION="false"  # Set to true for production

# CloudWatch Logs Configuration
export LOG_RETENTION_DAYS="30"

# Parameter Store Configuration
export PARAMETER_STORE_PREFIX="/ecs"

# Tags
export TAG_PROJECT="ECS-Infrastructure"
export TAG_MANAGED_BY="Scripts"
export TAG_ENVIRONMENT="production"

# Helper function to get AWS account ID
get_aws_account_id() {
    aws sts get-caller-identity --profile "$AWS_PROFILE" --query Account --output text
}

# Helper function to run AWS CLI commands with profile
aws_cmd() {
    aws --region "$AWS_REGION" --profile "$AWS_PROFILE" "$@"
}

# Export AWS account ID (will be validated later)
export AWS_ACCOUNT_ID=""

# Colors for output
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export NC='\033[0m' # No Color

# Print functions
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Validate AWS_PROFILE is set
validate_aws_profile() {
    if [ -z "$AWS_PROFILE" ]; then
        print_error "AWS_PROFILE is not set in config.sh. Please set it before running this script."
        print_error "Example: export AWS_PROFILE=\"temp_resources\""
        exit 1
    fi

    # Check if AWS profile exists
    if ! aws configure list-profiles 2>/dev/null | grep -q "^${AWS_PROFILE}$"; then
        print_error "AWS profile '$AWS_PROFILE' is not configured."
        print_error "Please configure it using: aws configure --profile $AWS_PROFILE"
        exit 1
    fi

    # Check if AWS credentials are configured for the profile
    if ! aws_cmd sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials are not configured for profile '$AWS_PROFILE'."
        print_error "Please configure credentials using: aws configure --profile $AWS_PROFILE"
        exit 1
    fi
}

# Validate AWS profile and get account ID
validate_aws_profile
export AWS_ACCOUNT_ID=$(get_aws_account_id)
