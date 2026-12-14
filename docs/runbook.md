# Task Management API — Runbook

## Service Overview

- **Service:** Task Management API (Spring Boot 4.2, Java 21)
- **Database:** PostgreSQL 17
- **Namespace:** `dev`
- **Monitoring namespace:** `monitoring`

## Accessing Dashboards

```bash
# Grafana (dashboards)
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80

# Prometheus (raw queries)
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
```

- Grafana: http://localhost:3000 (get password: `kubectl get secret -n monitoring monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d`)
- Prometheus: http://localhost:9090

## Alerts

| Alert | Severity | Condition | Action |
|-------|----------|-----------|--------|
| TargetDown | critical | App pod unreachable for >1 min | Check pod logs and status |
| HighErrorRate | critical | >10% of requests return 5xx for >2 min | Check database connectivity and app logs |
| PostgresDown | critical | No ready PostgreSQL pod for >1 min | `kubectl get pods -n dev -l app=postgres`, scale it back to 1 (see CrashLoopBackOff section) |
| HighLatency | warning | Avg response time >1s for >2 min | Check resource saturation and database performance |
| ErrorBudgetBurn | critical | 5xx ratio >1.44% over 5 min and 1 h (SLO budget burning 14.4x too fast) | Same as HighErrorRate; treat as an SLO breach in progress |

## Common Issues

### App pods in CrashLoopBackOff

**Symptoms:** Pods restart repeatedly, TargetDown alert fires.

**Diagnosis:**
```bash
kubectl get pods -n dev
kubectl logs -n dev deploy/task-management-api --tail=50
```

**Common causes:**
1. Database is down — check Postgres pod status
2. Wrong database credentials — check the `postgres-secret` secret
3. Database not ready yet — wait for Postgres readiness probe to pass

**Fix:**
```bash
# Check Postgres
kubectl get pods -n dev -l app=postgres

# If Postgres is down, scale it back
kubectl scale deployment postgres --replicas=1 -n dev

# Restart app pods after Postgres is ready
kubectl rollout restart deployment/task-management-api -n dev
```

### High Error Rate

**Symptoms:** HighErrorRate alert fires, error panel spikes in Grafana.

**Diagnosis:**
```bash
kubectl logs -n dev deploy/task-management-api --tail=100 | grep ERROR
kubectl exec -n dev deploy/task-management-api -- curl -s localhost:8080/health
```

**Fix:** Depends on root cause — typically database connectivity or resource exhaustion.

### High Latency

**Symptoms:** HighLatency alert fires, latency panel shows >1s response times.

**Diagnosis:**
```bash
kubectl top pods -n dev
kubectl exec -n dev deploy/postgres -- pg_isready -U task_user -d task_management
```

**Fix:** Consider scaling replicas or increasing resource limits.

## Centralized Logging (Loki)

Logs from all pods are collected by Promtail and stored in Loki. Query them in Grafana under **Explore > Loki**.

### Example LogQL Queries

```logql
# All logs from the API
{namespace="dev", container="task-management-api"}

# Only error-level logs
{namespace="dev", container="task-management-api"} |= "ERROR"

# Logs from Postgres
{namespace="dev", container="postgres"}

# Search for a specific request or keyword
{namespace="dev", container="task-management-api"} |= "exception"

# Filter by JSON field (ECS structured logs)
{namespace="dev", container="task-management-api"} | json | log.level="ERROR"
```
