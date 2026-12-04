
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

### Image traceability

The Docker image is tagged with its Git commit SHA:

`2588159d9f63cad9ab05990c1ead2b84b14089e9`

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
