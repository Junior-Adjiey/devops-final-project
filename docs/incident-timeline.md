# Incident Timeline — Database Outage

**Date:** 2026-12-06
**Duration:** ~15 minutes
**Severity:** Critical
**Environment:** dev (Kind cluster)

## Timeline

| Time (UTC+1) | Event |
|--------------|-------|
| 13:22 | PostgreSQL deployment scaled to 0 replicas (simulated outage) |
| 13:22 | App pods begin failing — cannot connect to database |
| 13:23 | All 3 app pods enter CrashLoopBackOff |
| 13:23 | Prometheus targets for task-management-api go DOWN |
| 13:24 | TargetDown alert transitions to `pending` |
| 13:25 | TargetDown alert transitions to `firing` |
| 13:25 | Grafana dashboard shows traffic drop to 0 req/s, saturation flatlines |
| 13:33 | PostgreSQL deployment scaled back to 1 replica |
| 13:34 | Postgres pod becomes ready |
| 13:35 | App pods still in CrashLoopBackOff (exponential backoff delay) |
| 13:36 | Rollout restart issued for app deployment |
| 13:38 | All 3 new app pods running and passing readiness probes |
| 13:38 | Prometheus targets return to UP |
| 13:40 | TargetDown alert returns to `inactive` |
| 13:40 | Grafana dashboard shows traffic restored |

## Incident Lifecycle

| Phase | Time | What happened |
|-------|------|---------------|
| Detect | 13:25 | `TargetDown` alert fired (3 min after the fault); dashboard showed traffic at 0 |
| Mitigate | 13:33 | PostgreSQL scaled back to 1 replica |
| Fix | 13:36 | `kubectl rollout restart` on the app to skip the CrashLoopBackOff delay |
| Verify | 13:38 | 3 pods Running and ready, Prometheus targets UP |
| All-clear | 13:40 | Alert back to `inactive`, traffic restored on the dashboard |

## Key Observations

- The app has a hard dependency on PostgreSQL — when the database is unavailable, the app crashes entirely rather than degrading gracefully.
- CrashLoopBackOff exponential backoff delayed recovery even after Postgres was restored. A manual `rollout restart` was needed.
- The TargetDown alert fired about 3 minutes after the outage (13:22 to 13:25), which is within our SLO monitoring window.
