# Blameless Postmortem — Database Outage

**Date:** 2026-12-06
**Authors:** Yorgo Haykal
**Status:** Resolved

## Summary

A simulated PostgreSQL outage caused a complete service disruption of the Task Management API. All 3 app pods crashed because the application cannot start without a database connection. The TargetDown alert fired within 2 minutes. Service was restored after scaling Postgres back up and restarting the app pods. Total downtime: ~15 minutes.

## Impact

- **Duration:** ~15 minutes
- **Users affected:** All — the API was completely unavailable
- **Data loss:** None — PostgreSQL data was preserved (only the deployment was scaled to 0)

## Root Cause

The application has a hard dependency on PostgreSQL at startup. When the database becomes unavailable, Spring Boot fails to initialize the data source and the application crashes. Kubernetes restarts the pods, but they crash again immediately because Postgres is still down, entering a CrashLoopBackOff cycle.

## Detection

- **TargetDown alert** fired after 1 minute of pods being unreachable (pending at 13:24, firing at 13:25)
- **Grafana dashboard** showed traffic dropping to 0 and saturation flatline
- Prometheus targets page showed all 3 endpoints as DOWN

## Resolution

1. Scaled PostgreSQL deployment back to 1 replica
2. Waited for Postgres readiness probe to pass
3. Issued `kubectl rollout restart` on the app deployment to bypass CrashLoopBackOff backoff delay
4. Verified all pods returned to Running state and Prometheus targets showed UP

## Lessons Learned

### What went well
- The TargetDown alert detected the outage quickly (within 2 minutes)
- The Grafana dashboard clearly showed the impact (traffic drop, saturation flatline)
- Recovery steps were straightforward

### What could be improved
- The app should handle database unavailability more gracefully (retry connection instead of crashing)
- CrashLoopBackOff backoff caused delayed recovery even after the root cause was fixed
- Consider adding a startup probe with a longer failure threshold to allow time for database recovery

## Action Items

| Action | Priority | Status |
|--------|----------|--------|
| Add startup probe to tolerate slow database startup | Medium | To do |
| Document recovery steps in runbook | High | Done |
| Consider database connection retry logic in Spring Boot config | Low | To do |

## SLO Review

- **Availability SLO:** 99.9% of requests return a non-5xx response — this incident would have breached the SLO if it occurred in production
- **Latency SLO:** 95% of requests complete within 1 second — not applicable during this incident (no requests were served)
