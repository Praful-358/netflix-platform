# Netflix: Cloud-Native DevSecOps Platform

An enterprise-style, cloud-native video streaming and browsing platform built using React and Node.js, deployed on Amazon EKS.

The project demonstrates an end-to-end AWS DevSecOps implementation covering infrastructure provisioning, CI/CD automation, security scanning, container orchestration, GitOps-based deployments, autoscaling, centralized monitoring and cloud security.

The platform uses Terraform for Infrastructure as Code, Jenkins for CI, Amazon ECR for container image management, Argo CD and Helm for GitOps-based CD, and Prometheus, Grafana and CloudWatch for observability.

## Architecture Overview

```text
Developer
    |
  GitHub
    |
  Jenkins CI Pipeline
    |
    |-- Application Tests
    |-- SonarQube Code Quality
    |-- OWASP Dependency-Check
    |-- Trivy Security Scanning
    |
  Docker Build
    |
  Amazon ECR
    |
    | Commit updated image tags
    v
GitOps Repository
(Helm Values)
    |
  Argo CD
    |
  Amazon EKS
    |
    |-- Frontend Pods (React)
    |-- Backend Pods (Node.js)
    |-- Horizontal Pod Autoscaler
    |-- Cluster Autoscaler
    |
    v
  RDS PostgreSQL
  (Private Database Subnets)


Internet Users
    |
  Route 53
    |
  AWS WAF
    |
  Application Load Balancer
    |
  AWS EKS
    |
  Frontend / Backend
    |
  RDS PostgreSQL
```

## Technology Stack and Repository Structure

| Architecture component | Implementation / Repository location |
|---|---|
| React frontend | `frontend/` |
| Node.js backend – TMDB API proxy, watchlist API, PostgreSQL integration, metrics and health probes | `backend/` |
| Amazon VPC – 10.0.0.0/16, two Availability Zones, public, private application and private database subnets, NAT Gateway per AZ | `infra/terraform/vpc.tf` |
| Amazon EKS – managed node groups, EKS Pod Identity and gp3 storage | `infra/terraform/eks.tf` |
| EKS Cluster Autoscaler – IAM policy, IAM role and Pod Identity association | `infra/terraform/cluster-autoscaler.tf` |
| Amazon ECR – immutable image tags and image scanning on push | `infra/terraform/ecr.tf` |
| Amazon RDS PostgreSQL – encryption, TLS enforcement, Single-AZ and optional Multi-AZ | `infra/terraform/rds.tf` |
| AWS Secrets Manager and IAM – Pod Identity and External Secrets integration | `infra/terraform/secrets.tf`, `iam.tf`, `helm/netflix/templates/external-secret.yaml` |
| Application Load Balancer and AWS Load Balancer Controller | `infra/terraform/addons.tf`, `helm/netflix/templates/ingress.yaml` |
| AWS WAF – Web ACL and managed security rules | `infra/terraform/waf.tf` |
| Route 53 and ExternalDNS – optional DNS automation | `infra/terraform/addons.tf` |
| Jenkins and SonarQube infrastructure | `infra/terraform/jenkins.tf`, `jenkins/` |
| Jenkins CI pipeline – testing, SonarQube, OWASP, Trivy, ECR push and GitOps image tag update | `jenkins/Jenkinsfile` |
| Helm deployment – HPA, rolling updates, Pod Disruption Budget, probes and hardened containers | `helm/netflix/` |
| Argo CD – GitOps synchronization, self-healing and pruning | `argocd/netflix-app.yaml` |
| Prometheus and Grafana – application monitoring, dashboards and alert rules | `monitoring/`, `helm/netflix/templates/monitoring.yaml` |
| Amazon CloudWatch – Container Insights, logs and alarms | `infra/terraform/addons.tf`, `alerts.tf` |
| Amazon SNS – monitoring and security notifications | `infra/terraform/alerts.tf` |
| AWS CloudTrail – account-level API activity auditing | `infra/terraform/cloudtrail.tf` |

## Infrastructure and Deployment Capabilities

### Infrastructure as Code

All AWS infrastructure is provisioned using Terraform, including:

- Custom VPC with public and private subnet separation.
- Multi-AZ networking and NAT Gateways.
- Amazon EKS with managed node groups.
- IAM roles and EKS Pod Identity associations.
- Amazon ECR repositories.
- Amazon RDS PostgreSQL.
- Application Load Balancer integration.
- AWS WAF and security configurations.
- Monitoring and alerting infrastructure.

### Kubernetes Autoscaling

The platform implements two levels of Kubernetes autoscaling:

**Horizontal Pod Autoscaler (HPA)**

- Automatically scales frontend and backend replicas based on configured resource utilization.
- Frontend: minimum 2 and maximum 6 replicas.
- Backend: minimum 2 and maximum 8 replicas.

**Cluster Autoscaler**

- Automatically adjusts EKS managed node group capacity when pods cannot be scheduled due to insufficient cluster resources.
- Uses AWS Auto Scaling to provision and terminate EC2 worker nodes.
- Uses IAM permissions and EKS Pod Identity rather than static AWS credentials.

The Terraform IAM and Pod Identity configuration is present. Helm deployment and end-to-end node scaling validation are pending.

## CI/CD and GitOps Workflow

The project follows a separation-of-responsibilities approach between Continuous Integration and Continuous Deployment.

**Continuous Integration – Jenkins**

1. Developer pushes application changes to GitHub.
2. Jenkins retrieves the source code.
3. Application tests are executed.
4. SonarQube performs static code analysis.
5. OWASP Dependency-Check scans application dependencies.
6. Trivy scans source files and container images.
7. Docker images are built and tagged using Git commit identifiers.
8. Images are pushed to Amazon ECR.
9. Jenkins updates the image tags in the GitOps repository.

**Continuous Deployment – Argo CD**

1. Argo CD monitors the GitOps repository.
2. Detects updated Helm values.
3. Synchronizes the desired application state with Amazon EKS.
4. Deploys updated frontend and backend containers.
5. Maintains the desired state using automated synchronization, self-healing and pruning.

Jenkins does not require direct Kubernetes cluster access. Argo CD pulls the desired deployment configuration from Git.

## Security Architecture

Security is integrated throughout the application lifecycle.

- **AWS WAF:** Protects the internet-facing application from common web exploits, SQL injection patterns and excessive request rates using managed and custom rules.
- **IAM and Pod Identity:** Provides workload-specific AWS permissions without static access keys.
- **AWS Secrets Manager:** Securely stores sensitive application credentials, including the TMDB API key.
- **SonarQube:** Performs static code analysis and enforces quality gates.
- **OWASP Dependency-Check:** Identifies vulnerable third-party application dependencies.
- **Trivy:** Scans source code and container images for security vulnerabilities.
- **Amazon ECR:** Stores container images with immutable tags and image scanning.
- **Kubernetes Security:** Containers run as non-root users with read-only root filesystems and configured health probes.
- **Network Security:** Application and database components run in private subnets with controlled security group access.
- **RDS Security:** Database encryption at rest and TLS-enforced connections.
- **EKS Secrets Encryption:** Uses AWS KMS envelope encryption.
- **AWS CloudTrail:** Records account API activity for auditing and governance.

## Monitoring and Observability

The platform implements application-level and AWS infrastructure monitoring.

**Prometheus**
- Collects application and Kubernetes metrics.
- Monitors frontend and backend services.
- Provides metrics for autoscaling and alerting.

**Grafana**
- Provides application and infrastructure dashboards.
- Visualizes performance and resource utilization.
- Displays configured alert information.

**Amazon CloudWatch**
- EKS Container Insights.
- Centralized application and infrastructure logs.
- CloudWatch alarms and monitoring.

**Amazon SNS**
- Sends notifications for configured infrastructure and application alerts.

## Run Locally (Without AWS)

Prerequisites: Docker, Docker Compose and a TMDB API key.

```bash
export TMDB_API_KEY=<your TMDB v3 key>

docker compose up --build
```

Open:

```text
http://localhost:8080
```

Run backend unit tests:

```bash
cd backend

npm ci

npm test
```

TMDB API key: https://www.themoviedb.org/settings/api

## Deploy to AWS

### Prerequisites

- AWS CLI configured with appropriate IAM permissions.
- Terraform >= 1.6.
- kubectl.
- Helm.
- jq.
- Docker.
- Git.
- GitHub repository access.

### Step 1: Configure Terraform

```bash
cd infra/terraform

cp terraform.tfvars.example terraform.tfvars
```

Configure the required values, including:

- AWS region.
- EKS cluster configuration.
- Admin CIDRs.
- Database configuration.
- Domain and ACM certificate settings, if using HTTPS.
- Optional WAF, Multi-AZ RDS, CloudTrail and SNS alerting features.

Export the TMDB API key:

```bash
export TF_VAR_tmdb_api_key=<your TMDB v3 key>
```

### Step 2: Bootstrap the Infrastructure

```bash
cd ../..

scripts/bootstrap.sh https://github.com/<you>/<this-repo>.git
```

The bootstrap script provisions the configured infrastructure using Terraform, configures kubectl, writes ECR repository URLs into the Helm production values and registers the Argo CD application.

### Step 3: Configure GitOps

Commit and push the generated production values:

```bash
git add helm/netflix/values-prod.yaml

git commit -m "Configure production ECR image repositories"

git push
```

### Step 4: Configure Jenkins

Follow:

```text
docs/jenkins-setup.md
```

Configure the required credentials, tools, SonarQube integration and pipeline settings.

Run the Jenkins pipeline to build, scan and push the frontend and backend images to ECR.

### Step 5: Verify the Deployment

Check application pods:

```bash
kubectl get pods -n netflix
```

Check services:

```bash
kubectl get svc -n netflix
```

Check ingress:

```bash
kubectl get ingress -n netflix
```

Check HPA:

```bash
kubectl get hpa -n netflix
```

Check Cluster Autoscaler after its Helm deployment:

```bash
kubectl get deployment cluster-autoscaler -n kube-system
```

Check Argo CD synchronization:

```bash
kubectl get applications -n argocd
```

### HTTPS and Domain Configuration

For HTTPS and custom domain access, configure:

- `domain_name`
- `acm_certificate_arn`
- `route53_zone_id`

in `terraform.tfvars`.

Run the environment values rendering script and commit the updated Helm configuration.

### Infrastructure Teardown

For complete environment cleanup:

```bash
scripts/destroy.sh
```

The script handles the ALB cleanup before VPC destruction.

Review persistent resources, backups and Terraform state before destroying the environment.

## Cost Management

The project retains an enterprise-style architecture, including multi-AZ networking, managed Kubernetes, database services, monitoring and security controls.

AWS infrastructure costs depend on deployment duration, instance sizes, data transfer, storage, NAT Gateway usage, WAF requests and monitoring volume.

For a practice environment, deploy the platform when required and tear down disposable infrastructure when it is not in use.

An indicative cost estimate should be treated as a planning estimate rather than a fixed AWS bill. Use AWS Pricing Calculator, AWS Budgets and Cost Explorer for actual cost tracking.

## Current Implementation Status and Limitations

- The original authoring environment did not execute `terraform apply`, Helm deployment or Docker image builds. Backend unit tests were executed. Run `terraform validate`, `make helm-lint` and `docker compose up --build` before relying on the complete deployment. See `docs/validation.md`.
- Terraform configuration for Cluster Autoscaler IAM permissions, IAM role and EKS Pod Identity association has been added. Helm deployment, Argo CD integration and actual worker-node scaling validation remain pending.
- HPA configuration is present in the Helm chart. End-to-end autoscaling behavior requires deployment and testing.
- Chart and provider versions are pinned and should be checked against currently supported releases.
- Jenkins and SonarQube share one EC2 instance. This is a project-level deployment choice; production environments should consider dedicated or managed services.
- User identity currently uses a demo header (`x-user-id`). Integrate Cognito or another OIDC-based identity provider before exposing watchlist functionality to real users.
- WAF configuration is optional and requires deployment and rule validation before claiming active protection.
- Multi-AZ RDS, CloudTrail and SNS alerting are configurable infrastructure features and require deployment to validate their operation.

## Project Objectives

This project demonstrates practical experience with:

- AWS cloud infrastructure and Terraform.
- Amazon EKS and Kubernetes administration.
- Docker and container orchestration.
- Jenkins CI/CD pipeline engineering.
- DevSecOps and automated security scanning.
- Amazon ECR and container image management.
- GitOps using Argo CD and Helm.
- Kubernetes HPA and Cluster Autoscaler.
- AWS IAM, Pod Identity and Secrets Manager.
- AWS WAF and cloud security.
- Prometheus, Grafana and CloudWatch.
- Infrastructure monitoring, alerting and cost governance.

**Project Goal:** Build and validate an end-to-end, enterprise-style AWS Cloud-Native DevSecOps platform using modern cloud, automation, security and observability practices.