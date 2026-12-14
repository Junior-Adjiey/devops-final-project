# Blameless Postmortem — Database Outage

**Date:** 2026-12-06
**Authors:** Yorgo Haykal
**Status:** Resolved

## Summary

A simulated PostgreSQL outage caused a complete service disruption of the Task Management API. All 3 app pods crashed because the application cannot start without a database connection. The TargetDown alert fired about 3 minutes after the fault. Service was restored after scaling Postgres back up and restarting the app pods. Total downtime: ~15 minutes.

## Impact

- **Duration:** ~15 minutes
- **Users affected:** All — the API was completely unavailable
- **Data loss:** None — PostgreSQL data was preserved (only the deployment was scaled to 0)

## Root Cause

The application has a hard dependency on PostgreSQL at startup. When the database becomes unavailable, Spring Boot fails to initialize the data source and the application crashes. Kubernetes restarts the pods, but they crash again immediately because Postgres is still down, entering a CrashLoopBackOff cycle.

### 5 Whys

1. **Why was the API unavailable?** All 3 app pods were in CrashLoopBackOff.
2. **Why were the pods crashing?** Spring Boot could not initialize the data source at startup because PostgreSQL was unreachable.
3. **Why was PostgreSQL unreachable?** Its deployment was scaled to 0 replicas (fault injected on purpose for the simulation).
4. **Why did the app not survive a database outage?** The application has a hard startup dependency on the database and no connection retry, and the probes do not distinguish "starting" from "broken".
5. **Why was nothing in place to absorb this?** Resilience to dependency failures was never defined as a requirement: the design only covered the nominal path, and there is no startup probe or retry policy.

**Systemic root cause:** the system was designed without a failure mode for its database dependency. The human action (scaling Postgres down) only revealed that gap.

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
- The TargetDown alert detected the outage quickly (about 3 minutes after the fault)
- The Grafana dashboard clearly showed the impact (traffic drop, saturation flatline)
- Recovery steps were straightforward

### What could be improved
- The app should handle database unavailability more gracefully (retry connection instead of crashing)
- CrashLoopBackOff backoff caused delayed recovery even after the root cause was fixed
- Consider adding a startup probe with a longer failure threshold to allow time for database recovery

## Action Items

| Action | Priority | Owner | Deadline | Status |
|--------|----------|-------|----------|--------|
| Add startup probe to tolerate slow database startup | Medium | Yorgo Haykal | 2026-12-18 | To do |
| Document recovery steps in runbook | High | Yorgo Haykal | 2026-12-07 | Done |
| Add database connection retry logic in Spring Boot config | Medium | Lucie Moreau | 2026-12-21 | To do |
| Add a Postgres-down alert so the cause is visible before the app alert | Medium | Léanna S | 2026-12-21 | To do |

## SLO Review

- **Availability SLO:** 99.9% of requests return a non-5xx response — this incident would have breached the SLO if it occurred in production
- **Latency SLO:** 95% of requests complete within 1 second — not applicable during this incident (no requests were served)
