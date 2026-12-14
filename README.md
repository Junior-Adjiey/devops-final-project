
# Task Management API

A REST API for task management, developed as part of the DevOps and Continuous Deployment final project at EFREI Paris.

## Tech Stack

- Java 21
- Spring Boot
- Spring Data JPA
- PostgreSQL 17
- Docker Compose
- Maven

## Features

- Create a task
- List all tasks
- Get a task by ID
- Update a task
- Delete a task
- Health check endpoint

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/tasks` | List all tasks |
| GET | `/tasks/{id}` | Get a task by ID |
| POST | `/tasks` | Create a task |
| PUT | `/tasks/{id}` | Update a task |
| DELETE | `/tasks/{id}` | Delete a task |
| GET | `/health` | Health check |

## Architecture

```
 Developer ──push/PR──▶ GitHub Actions ──▶ GHCR (image tagged with commit SHA)
                          test · lint · Trivy · terraform plan        │
                                    │ deploy (main)                   │ pull
                                    ▼                                 ▼
 ┌──────────────────────── Kind / Kubernetes cluster ─────────────────────────┐
 │  namespace dev / staging / prod / pr-<N>                                   │
 │   ┌─────────────────────┐  JDBC   ┌──────────────┐                         │
 │   │ task-management-api │────────▶│ PostgreSQL 17│   (Terraform creates    │
 │   │ Spring Boot (x3)    │         └──────────────┘    the namespaces)      │
 │   │ /health /prometheus │                                                  │
 │   └───────┬───────┬─────┘                                                  │
 │  scrape   │       │ stdout JSON logs        (namespace: monitoring)        │
 │           ▼       ▼                                                        │
 │   Prometheus ─▶ Alertmanager     Promtail ─▶ Loki                          │
 │        └──────────▶ Grafana ◀──────────────────┘                           │
 └────────────────────────────────────────────────────────────────────────────┘
```

More detail (data flow, environments, CI/CD, multi-cloud): [docs/architecture.md](docs/architecture.md).

## Getting Started

### Prerequisites

Make sure you have installed:

- Java JDK 21
- Docker Desktop
- Git

### 1. Clone the repository

```bash
git clone https://github.com/Junior-Adjiey/devops-final-project.git
cd devops-final-project
```

### 2. Configure environment variables

Create a `.env` file from the provided example.

On Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

On Linux or macOS:

```bash
cp .env.example .env
```

Open `.env` and replace `change_me` with your own PostgreSQL password.

**Never commit the `.env` file.**

### 3. Start PostgreSQL

Make sure Docker Desktop is running.

From the project root, execute:

```bash
docker compose up -d
```

PostgreSQL will be available on `localhost:5434`.

### 4. Configure Spring Boot

Set the `POSTGRES_PASSWORD` environment variable to the same password used in `.env`.

For IntelliJ IDEA, add it in:

`Run → Edit Configurations → Environment variables`

Or, if running from Windows PowerShell:

```powershell
$env:POSTGRES_PASSWORD = "your_password"
```

On Linux or macOS:

```bash
export POSTGRES_PASSWORD="your_password"
```

Replace `your_password` with your actual PostgreSQL password.

### 5. Run the application

Navigate to the application directory:

```bash
cd app
```

On Windows PowerShell:

```powershell
.\mvnw.cmd spring-boot:run
```

On Linux or macOS:

```bash
./mvnw spring-boot:run
```

The API will be available at:

http://localhost:8080

### 6. Verify the application

Health check:

```http
GET http://localhost:8080/health
```

List tasks:

```http
GET http://localhost:8080/tasks
```

Create a task:

```http
POST http://localhost:8080/tasks
Content-Type: application/json

{
  "title": "Configure CI/CD",
  "description": "Create the GitHub Actions pipeline",
  "status": "TODO"
}
```

Available statuses: `TODO`, `IN_PROGRESS`, `DONE`.



## Kubernetes Deployment

The application is deployed on Kubernetes using Kind and Kustomize.

Three environments are configured:
- Dev: 3 API replicas
- Staging: 2 API replicas
- Prod: 3 API replicas

Each environment has its own Namespace, Deployment, Service, ConfigMap and Secret.

The API uses liveness and readiness probes, CPU and memory requests and limits, and a RollingUpdate strategy.

### Deploy from scratch (Kind)

Prerequisites: Docker, [Kind](https://kind.sigs.k8s.io/), `kubectl`, Helm 3, Terraform 1.x. The image `ghcr.io/junior-adjiey/devops-final-project` must be pullable (public package, or an image pull secret).

```bash
# 1. Cluster
kind create cluster --name devops-lab

# 2. Namespace (Terraform, see "Infrastructure" below) or by hand:
kubectl create namespace dev

# 3. Secret source file read by Kustomize (git-ignored)
printf 'POSTGRES_PASSWORD=%s\n' "your_password" > k8s/base/secret.env

# 4. Application + PostgreSQL
kubectl apply -k k8s/overlays/dev
kubectl rollout status deployment/postgres -n dev
kubectl rollout status deployment/task-management-api -n dev

# 5. Check it
kubectl port-forward -n dev service/task-management-api 8080:8080
curl http://localhost:8080/health
```

Use `k8s/overlays/staging` or `k8s/overlays/prod` (with their own namespace) for the other environments. Then deploy the monitoring stack as described in [Deploy the Monitoring Stack](#deploy-the-monitoring-stack).

### Destroy

```bash
kubectl delete -k k8s/overlays/dev      # application and database
kubectl delete namespace monitoring     # monitoring stack (after helm uninstall monitoring loki -n monitoring)
kind delete cluster --name devops-lab   # everything
```

### Image traceability

Every Docker image is tagged with the Git commit SHA that built it (`ghcr.io/junior-adjiey/devops-final-project:<sha>`). On each push to `main`, the CI writes that SHA into the `images:` block of `k8s/overlays/dev/kustomization.yaml` before `kubectl apply -k`, so the running pods always match a commit. Check what is deployed with:

```bash
kubectl get deployment task-management-api -n dev -o jsonpath='{.spec.template.spec.containers[0].image}'
kubectl rollout history deployment/task-management-api -n dev
```

`k8s/base/deployment.yaml` keeps a default SHA so staging and prod can still be applied by hand.

### Multi-cloud

The Kubernetes manifests can be reused on AWS EKS, Google GKE, Azure AKS or on-premises Kubernetes clusters. Only infrastructure-specific settings, such as networking, storage and secrets, would need adaptation.

### Rollback

Rolling update and rollback have been tested successfully in the dev environment using `kubectl rollout`.

## Infrastructure (Terraform)

The `infra/` folder provisions the environments with Terraform.

```
infra/
  modules/app-env/   reusable module: one namespace per environment (with labels)
  envs/dev/          one root configuration per environment
  envs/staging/
  envs/prod/
  quickstart/        first Terraform exercise (Docker provider), not used by the project
```

Each environment calls the `app-env` module with its own `.tfvars` file (`env_name`) and exposes the `namespace` output. The application itself is still deployed with Kustomize (see above).

### Prerequisites

- Terraform 1.x (or OpenTofu)
- A running Kind cluster and a working `~/.kube/config` (`kind create cluster --name devops-lab`)

### Create an environment

From the repository root:

```bash
terraform -chdir=infra/envs/dev init
terraform -chdir=infra/envs/dev plan -var-file=dev.tfvars
terraform -chdir=infra/envs/dev apply -var-file=dev.tfvars
```

Replace `dev` with `staging` or `prod` for the other environments. On PowerShell, quote the arguments: `terraform "-chdir=infra/envs/dev" apply "-var-file=dev.tfvars"`.

If the namespace already exists (for example created by hand with `kubectl`), import it instead of recreating it:

```bash
terraform -chdir=infra/envs/dev import -var-file=dev.tfvars module.app_env.kubernetes_namespace.env dev
```

### Destroy an environment

```bash
terraform -chdir=infra/envs/dev destroy -var-file=dev.tfvars
```

**Warning:** deleting a namespace also deletes everything deployed inside it (API, database). Only destroy an environment you can redeploy.

### State management

- Each environment has its own state, stored locally in `infra/envs/<env>/terraform.tfstate`.
- State files and the `.terraform/` directory are never committed (see `.gitignore`), because a state can contain sensitive values. `.terraform.lock.hcl` is committed to pin provider versions.
- A shared remote state is not useful here: every developer runs their own local Kind cluster.
- On a real shared cluster, the state would move to a remote backend with locking (S3 with DynamoDB lock, GCS or Terraform Cloud), so that two `apply` runs cannot happen at the same time and the whole team sees the same state.

## Observability

### Metrics (Prometheus)

The application exposes Prometheus metrics at `/prometheus` via Spring Boot Actuator and Micrometer. Metrics include HTTP request counts, response times, JVM memory, CPU usage, and more.

A `ServiceMonitor` in the `monitoring` namespace tells Prometheus to scrape the app every 15 seconds:

```
monitoring/
  prometheus-rule.yaml     alerting rules (HighErrorRate, HighLatency, TargetDown, PostgresDown, ErrorBudgetBurn)
k8s/base/
  servicemonitor.yaml      Prometheus scraping configuration
```

### Dashboards (Grafana)

A custom Grafana dashboard covers the four golden signals:

| Panel | Signal | What it shows |
|-------|--------|---------------|
| Traffic | Rate | Requests per second by endpoint |
| Errors | Errors | Percentage of 5xx responses |
| Latency | Latency | Average response time per endpoint |
| Saturation | Saturation | CPU usage and JVM heap memory |

Dashboard JSON: `monitoring/dashboards/task-management-api.json`

### Centralized Logging (Loki)

Logs are collected by Promtail and stored in Loki. The application uses structured JSON logging (ECS format) via Spring Boot's built-in `logging.structured.format.console=ecs`.

Query logs in Grafana under **Explore > Loki**:

```logql
{namespace="dev", container="task-management-api"}
{namespace="dev", container="task-management-api"} |= "ERROR"
{namespace="dev", container="task-management-api"} | json | log.level="ERROR"
```

### Alerting

Five alerts are defined in `monitoring/prometheus-rule.yaml`:

| Alert | Severity | Condition |
|-------|----------|-----------|
| TargetDown | critical | App pod unreachable for >1 min |
| HighErrorRate | critical | >10% of requests return 5xx for >2 min |
| PostgresDown | critical | No ready PostgreSQL pod for >1 min (kube-state-metrics) |
| HighLatency | warning | Avg response time >1s for >2 min |
| ErrorBudgetBurn | critical | 5xx ratio >1.44% over both 5 min and 1 h (burns the 99.9% availability SLO budget 14.4x too fast) |

**SLOs:**
- Availability: 99.9% of requests return a non-5xx response
- Latency: 95% of requests complete within 1 second

### Deploy the Monitoring Stack

```bash
# Prometheus + Grafana + Alertmanager
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
kubectl create namespace monitoring
helm install monitoring prometheus-community/kube-prometheus-stack -n monitoring

# Loki + Promtail (centralized logging)
helm repo add grafana https://grafana.github.io/helm-charts
helm install loki grafana/loki-stack -n monitoring --set promtail.enabled=true --set loki.persistence.enabled=false

# Apply ServiceMonitor and alerting rules
kubectl apply -f k8s/base/servicemonitor.yaml
kubectl apply -f monitoring/prometheus-rule.yaml
```

Access Grafana:
```bash
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
# Get password:
kubectl get secret -n monitoring monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d
```

### Incident Response

An incident simulation (database outage) was performed and documented:

- `docs/runbook.md` — operational guide with diagnosis and recovery steps
- `docs/incident-timeline.md` — minute-by-minute incident log
- `docs/postmortem.md` — blameless postmortem with root cause analysis and action items
