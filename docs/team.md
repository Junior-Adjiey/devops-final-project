# Team, Contributions and GenAI Usage

## Individual contribution statement

> Draft written from the git history. Each member must read, correct and approve their own paragraph before submission.

**Junior Adjiey (GitHub: Junior-Adjiey).** Built the application and the delivery pipeline: initialised the Spring Boot project, implemented the task REST API on PostgreSQL with its unit tests, wrote the multi-stage non-root Dockerfile, and set up the GitHub Actions pipeline (Maven tests with a PostgreSQL service, Checkstyle, Trivy image scan, publication to GHCR tagged with the commit SHA, and automated deployment to a Kind cluster). Also wrote the initial setup guide in the README.

**Lucie Moreau.** Designed the Kubernetes deployment: Deployment, Service, ConfigMap and PostgreSQL manifests in `k8s/base`, the dev, staging and prod Kustomize overlays, probes, resource requests and limits, replicas and the rolling update strategy, and the secret handling kept out of git.

**Léanna S.** Owned Infrastructure as Code: the reusable Terraform module for environment namespaces, the dev, staging and prod configurations, the per-pull-request ephemeral preview environment, and the `terraform` workflow (fmt, validate, plan, create and destroy preview). Also reorganised the repository layout and, at the end of the project, reviewed it against the grading guidelines: dependency scan in the CI, commit-SHA image tagging through Kustomize, pinned runtime image, postmortem 5 Whys and action owners, and README architecture and deployment sections.

**Yorgo Haykal.** Owned observability and incident response: Micrometer metrics and structured JSON logging, the ServiceMonitor, the Grafana golden-signals dashboard, the Prometheus alert rules and SLOs, Loki log collection with example queries, and the database-outage simulation with its timeline, runbook and blameless postmortem. Also wrote `docs/architecture.md`.

## GenAI usage declaration

> Draft. Every member must confirm or complete their line. Declare what was really used, including tools not listed here.

| Member | Tool | Used for | Reviewed by |
|--------|------|----------|-------------|
| Léanna S | Claude Code (Anthropic) | Gap analysis of the repository against the project guidelines; edits to `ci.yml`, `Dockerfile`, `k8s/base/deployment.yaml`, README, postmortem and timeline; drafting of this file | Léanna S, who read and approved each change |
| Junior Adjiey | _to complete_ | _to complete_ | _to complete_ |
| Lucie Moreau | _to complete_ | _to complete_ | _to complete_ |
| Yorgo Haykal | _to complete_ | _to complete_ | _to complete_ |

Team rules: generated content is read and understood before being committed, no secret is pasted into a prompt, and the team remains responsible for everything in the repository.
