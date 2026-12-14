# Architecture Overview

## System Components

```
┌─────────────────────────────────────────────────────────────┐
│                     Kind Cluster                            │
│                                                             │
│  ┌─────────────── dev namespace ──────────────────────┐     │
│  │                                                    │     │
│  │  ┌──────────────────┐    ┌───────────────────┐     │     │
│  │  │ Task Management  │───▶│   PostgreSQL 17   │     │     │
│  │  │ API (x3 pods)    │    │   (1 pod)         │     │     │
│  │  │ Spring Boot 4.2  │    └───────────────────┘     │     │
│  │  │ Java 21          │                              │     │
│  │  │                  │                              │     │
│  │  │ /health          │                              │     │
│  │  │ /prometheus      │                              │     │
│  │  │ /tasks           │                              │     │
│  │  └──────┬───────────┘                              │     │
│  │         │                                          │     │
│  └─────────┼──────────────────────────────────────────┘     │
│            │ scrape /prometheus                             │
│  ┌─────────┼──── monitoring namespace ────────────────┐     │
│  │         │                                          │     │
│  │  ┌──────▼───────┐  ┌──────────┐  ┌─────────────┐   │     │
│  │  │  Prometheus  │  │ Grafana  │  │ Alertmanager│   │     │
│  │  │              │  │          │  │             │   │     │
│  │  │ServiceMonitor│  │Dashboards│  │ Alert rules │   │     │
│  │  └──────────────┘  └──────────┘  └─────────────┘   │     │
│  │                                                    │     │
│  │  ┌──────────┐      ┌──────────┐                    │     │
│  │  │  Loki    │◀─────│ Promtail │                    │     │
│  │  │ (logs)   │      │ (collect)│                    │     │
│  │  └──────────┘      └──────────┘                    │     │
│  │                                                    │     │
│  └────────────────────────────────────────────────────┘     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## Data Flow

1. **Requests** come into the Task Management API through a ClusterIP Service
2. **Metrics** are exposed at `/prometheus` by Micrometer and scraped by Prometheus every 15s via a ServiceMonitor
3. **Logs** are written to stdout in ECS JSON format, collected by Promtail from each node, and sent to Loki
4. **Dashboards** in Grafana query Prometheus (metrics) and Loki (logs)
5. **Alerts** are evaluated by Prometheus and routed through Alertmanager

## Environments

| Environment | Namespace | API Replicas | Purpose |
|-------------|-----------|--------------|---------|
| Dev | `dev` | 3 | Development and testing |
| Staging | `staging` | 2 | Pre-production validation |
| Prod | `prod` | 3 | Production |
| Preview | `pr-<N>` | 1 | Per-PR ephemeral environment |

Environments are provisioned by Terraform (`infra/`) and applications are deployed with Kustomize (`k8s/overlays/`).

## CI/CD Pipeline

```
Push/PR ──▶ GitHub Actions
              ├── Test (Maven + Checkstyle + Trivy dependency scan)
              ├── Docker Build (Buildx + Trivy image scan)
              ├── Publish to GHCR (on main, tagged with commit SHA)
              └── Deploy to Kind (Kustomize apply + health check)
```

## Multi-Cloud Portability

The Kubernetes manifests and Helm charts are cloud-agnostic. To deploy on a managed Kubernetes service:

- **AWS EKS / Google GKE / Azure AKS:** Replace Kind with the managed cluster, update `~/.kube/config`, and adapt storage classes and ingress controllers
- **Terraform:** Swap the Kubernetes provider config to point at the managed cluster; add cloud-specific resources (load balancer, managed database) as needed
- **Secrets:** Move from Kubernetes Secrets to a cloud secret manager (AWS Secrets Manager, GCP Secret Manager, Azure Key Vault)
- **State:** Move Terraform state from local to a remote backend with locking (S3 + DynamoDB, GCS, Terraform Cloud)
