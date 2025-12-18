# AWS ECS Infrastructure Deployment Scripts (AWS CLI)

This folder contains **step-by-step bash scripts** that provision the infrastructure needed for this repository (VPC → ECS Fargate → ALB → RDS → SSM) using the **AWS CLI**.

Use these scripts when you want a **manual, CLI-driven** setup (instead of Terraform).

---

## Directory structure

- **`config.sh`**: your input variables (region, names, DB settings, desired counts, etc.)
- **`deploy-all.sh`**: runs all steps in sequence
- **`01-networking.sh`**: VPC, subnets, NAT gateways, route tables, security groups
- **`02-iam-roles.sh`**: ECS task execution role + task roles
- **`03-ecr-repositories.sh`**: ECR repositories
- **`04-rds-database.sh`**: PostgreSQL RDS instance
- **`05-ecs-cluster.sh`**: ECS cluster (Fargate)
- **`06-application-load-balancer.sh`**: ALB, target groups, listener rules
- **`07-cloudwatch-logs.sh`**: CloudWatch log groups
- **`08-ecs-task-definitions.sh`**: registers ECS task definitions
- **`09-ecs-services.sh`**: creates ECS services
- **`10-parameter-store.sh`**: creates SSM Parameter Store parameters
- **`.resources.sh`** *(auto-generated)*: exports created resource IDs/ARNs (**do not edit manually**)

---

## Prerequisites

- **AWS CLI v2** installed (`aws --version`)
- **Bash** shell (macOS/Linux/WSL)
- An AWS IAM identity with permissions for: **EC2, IAM, ECR, RDS, ECS, ELBv2, CloudWatch Logs, SSM**

---

## One-time setup

### 1) Configure AWS profile

These scripts use the AWS CLI profile set in `config.sh` (default is `temp_resources`).

```bash
aws configure --profile temp_resources
```

### 2) Edit `config.sh`

Open `scripts/config.sh` and confirm:

- **`AWS_PROFILE`** is set (required)
- **`AWS_REGION`** is correct
- **`PROJECT_NAME`** is correct (used to name all resources)
- **`DB_PASSWORD`** is set (required)
- **`DB_ENGINE_VERSION`** is valid for your region

### 3) Make scripts executable

```bash
chmod +x /scripts/*.sh
```

---

## Recommended run order (important)

Most scripts depend on outputs from previous steps (stored in `.resources.sh`).

**Recommended sequence:**

```bash
./01-networking.sh
./02-iam-roles.sh
./03-ecr-repositories.sh
./04-rds-database.sh
./05-ecs-cluster.sh
./06-application-load-balancer.sh
./07-cloudwatch-logs.sh
./08-ecs-task-definitions.sh
./10-parameter-store.sh
./09-ecs-services.sh
```

### Why Step 10 before Step 9?

The ECS services (Step 9) start tasks immediately. The backend task reads DB settings from SSM Parameter Store; if parameters are missing, tasks will fail.

---

## Deploy all steps

```bash
./deploy-all.sh
```

Note: depending on what already exists in your account, you might see “already exists” errors. This setup is not designed to be perfectly idempotent.

---

## What each step creates (high level)

### `01-networking.sh`
- VPC, public/private subnets, route tables, NAT gateways
- Security groups: ALB SG, ECS SG, RDS SG

### `02-iam-roles.sh`
- **Task execution role** (used by ECS agent to pull from ECR, write logs, fetch SSM secrets)
- **Task roles** (permissions used by the containers at runtime)

**SSM SecureString note**: if you store parameters as `SecureString`, the execution role typically needs `kms:Decrypt` (usually restricted via a `kms:ViaService` condition).

### `03-ecr-repositories.sh`
- Creates ECR repositories for frontend/backend

### `04-rds-database.sh`
- Creates a PostgreSQL RDS instance (can take 10–15 minutes)

### `06-application-load-balancer.sh`
- Creates ALB
- Target groups:
  - frontend target group health path: `/`
  - backend target group health path: `/api/health`
- Listener routing:
  - **default** (anything not matching `/api/*`) → frontend
  - `/api/*` → backend

### `10-parameter-store.sh`
- Creates `/ecs/backend/*` DB parameters and `/ecs/frontend/API_URL`

---

## Verification

### 1) Check ECS services

```bash
aws ecs describe-services \
  --cluster ecs-production-cluster \
  --services ecs-production-frontend-service ecs-production-backend-service \
  --query 'services[].{name:serviceName,desired:desiredCount,running:runningCount,status:status}'
```

### 2) Check ALB endpoints

- Frontend: `http://<ALB_DNS_NAME>/`
- Backend: `http://<ALB_DNS_NAME>/api/health` and `http://<ALB_DNS_NAME>/api/files`

### 3) Check logs

CloudWatch log groups:
- `/ecs/frontend`
- `/ecs/backend`

---

## Common issues & fixes

### RDS: “Cannot find version … for postgres”
Your `DB_ENGINE_VERSION` must exist in your region.

List supported versions:

```bash
aws rds describe-db-engine-versions \
  --engine postgres \
  --query 'DBEngineVersions[].EngineVersion' \
  --output text \
  --region us-east-1
```

### ECS: “unable to assume role … taskRoleArn … pass this role”
- Ensure the task definition references the **actual role names created by scripts** (usually `${PROJECT_NAME}-…`).
- Ensure the role trust policy includes `ecs-tasks.amazonaws.com`.

### Backend DB: “no pg_hba.conf entry … no encryption”
This commonly means RDS expects SSL.

- Enable SSL in backend container environment:
  - `DB_SSL=true`
  - `DB_SSL_REJECT_UNAUTHORIZED=false` (or install the AWS RDS CA bundle for strict validation)

### Backend DB: `SELF_SIGNED_CERT_IN_CHAIN`
- Set `DB_SSL_REJECT_UNAUTHORIZED=false` (quick fix), or properly provide AWS RDS CA cert bundle.

### ALB: `/health` returns 503 but `/api/...` works
Expected if your backend is only routed on `/api/*`. `/health` (without `/api`) goes to the frontend target group.

### ECS task `healthStatus` is `UNKNOWN`
That’s normal unless you define a **container healthCheck** in the ECS task definition. ALB target group health can still be green.

---

## Cleanup (manual)

Delete in reverse order:

1. ECS services
2. task definitions
3. SSM parameters
4. CloudWatch log groups
5. ALB + target groups
6. ECS cluster
7. RDS
8. ECR repos
9. IAM roles
10. VPC/networking

**Warning:** deleting the VPC deletes resources inside it.

---

## References

- AWS CLI docs: `https://docs.aws.amazon.com/cli/latest/reference/`
