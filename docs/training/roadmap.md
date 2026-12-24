# Kubernetes and Cloud Platform Engineering — Training Roadmap

**Planning baseline:** December 10, 2026  
**Target:** March 2027 integrated portfolio project (aspirational; scope expanded December 17)
**Updated:** December 17, 2026

## Purpose and handoff to a dedicated training conversation

This document consolidates the Kubernetes training discussions from the job search. Use it as the starting context for a separate technical training conversation. Keep job applications and CV work in the job-hunting conversation.

John is an experienced software and infrastructure engineer with production Azure, Terraform, Bicep, PowerShell, Bash, Ruby, Chef, GitHub Actions and Buildkite experience. He has built and operated self-service cloud infrastructure supporting multiple engineering teams and hundreds of contributors, including mandatory FIPS testing. Kubernetes is a developing skill, not yet production-scale operational experience. The goal is to close that gap through practical engineering work, not simply memorize interview answers.

## Why this matters

Recent job descriptions have repeatedly highlighted Kubernetes operations, advanced Terraform, GitOps, observability and progressive delivery. OpenAI delivery engineering, Airbnb cloud infrastructure, Docker platform engineering and Eclypsium DevOps are useful examples of the capabilities employers seek. Distinguish credible stretch jobs from positions requiring immediate ownership of technologies not yet mastered.

## Current starting point

- Windows 11 Enterprise workstation, Hyper-V and Minikube v1.39.0; Kubernetes v1.37.0.
- Previously established a working single-node cluster with system pods running, deployed sample applications, inspected labels and tested service access through a proxy.
- Studied nodes, pods, containers, sidecars, ReplicaSets, Deployments, Services, control plane, profiles and contexts.
- Minikube profiles manage local cluster infrastructure; kubeconfig contexts select a cluster, user and optional namespace for kubectl. A context is not a Deployment. Minikube creates or updates kubeconfig entries as it provisions clusters.
- Technitium DNS previously conflicted with local virtualization/container networking; it was moved to 192.168.50.223. Check current settings before changing networking again.
- Recent workstation instability following a RAM upgrade is a separate troubleshooting issue. Verify stability before long-running labs; do not assume hardware faults are Kubernetes faults.

## Training cadence

Prioritize Kubernetes daily while maintaining sufficient job-search activity for unemployment requirements. A suggested intensive schedule is approximately one hour of job searching per weekday and up to 25 hours of technical training per week, adjusted for interviews and other commitments. A smaller sustainable daily minimum is 60 minutes of structured study, 60 minutes of hands-on work and 15 minutes of documentation. These are planning targets, not rigid obligations.

Use a practical learning cycle: explain the concept, build it, inspect it, deliberately break it, diagnose it, repair it, and document what happened. Keep commands and notes in OneNote and reusable manifests/code in Git.

## December 2026 — Kubernetes fundamentals

### Week 1: Local cluster architecture and workloads

- Hyper-V, Minikube, kubeconfig and kubectl; create multiple profiles and switch contexts.
- Control plane: API server, etcd, scheduler and controllers; worker nodes, kubelet and container runtime.
- Declarative desired state, reconciliation, labels and selectors.
- Pods, Deployments, ReplicaSets, Services, sidecars, namespaces.
- Deploy, scale, expose, update and roll back a sample application.
- Inspect logs, events, resource status and service endpoints.

Example PowerShell-compatible practice commands (use disposable lab profiles):

```powershell
minikube start -p lab-a --driver=hyperv
minikube start -p lab-b --driver=hyperv
minikube profile list
kubectl config get-contexts
kubectl config use-context lab-a
kubectl config current-context
kubectl get nodes -o wide
kubectl get pods -A
kubectl create deployment demo --image=nginx
kubectl expose deployment demo --port=80 --type=ClusterIP
kubectl scale deployment demo --replicas=3
kubectl get deployments,replicasets,pods,services
kubectl describe deployment demo
kubectl logs deployment/demo
kubectl port-forward service/demo 8080:80
# In a separate terminal: curl.exe http://localhost:8080
# Stop port-forward before continuing.
kubectl config use-context lab-b
kubectl get deployments
# Repair/update kubeconfig context for an existing profile if necessary:
minikube update-context -p lab-a
```

### Week 2: Networking, configuration, storage and security

- ClusterIP, NodePort, LoadBalancer, DNS, service discovery, Ingress and network policies.
- ConfigMaps, Secrets, environment variables and mounted configuration; avoid committing secrets.
- PersistentVolumes, PersistentVolumeClaims, StorageClasses and StatefulSets.
- Service accounts, RBAC, least privilege and namespace isolation.
- Readiness, liveness and startup probes; CPU/memory requests and limits.
- Helm charts, values, releases, upgrades and rollbacks; introductory Kustomize.

### Weeks 3–4: Delivery and operational foundations

- Build a container image, publish it to a registry, and deploy through GitHub Actions.
- Practice rolling updates, scaling, failure diagnosis and rollback.
- Introduce Terraform-managed infrastructure and AKS if fundamentals are ready.
- Introduce Prometheus/Grafana, metrics, logs, alerts and basic SLIs/SLOs.
- Review and document; carry unfinished topics into January rather than rushing.

**Exit criteria:** Independently explain Kubernetes architecture and deploy, expose, scale, update, troubleshoot and recover a small application using declarative manifests.

### December extension — stateful workload preparation

After current fundamentals exercises, practice PVCs, StatefulSets and data persistence across Pod replacement using a disposable database. Do not interrupt the current lab sequence or mark new work complete without evidence.

## January 2027 — AKS, advanced Terraform and GitOps

### Azure Kubernetes Service

- Provision AKS, node pools, Azure networking and Azure Container Registry.
- Explore Entra ID, workload identity, Key Vault integration and least privilege.
- Deploy applications with Helm; practice storage, ingress, resource controls, scaling and upgrades.
- Understand Azure Monitor integration and operational costs.

### Terraform depth (explicitly added during the Eclypsium assessment)

- Reusable modules, inputs, outputs, provider configuration and version constraints.
- Remote state, locking, secure state access and recovery.
- Environment separation (development/staging/production), separate state and promotion workflows.
- Plan/apply review, drift detection, imports and safe refactoring with moved blocks.
- Dependencies, lifecycle settings, replacement behavior and safe destruction.
- Build and test reusable AKS modules; document design decisions and failure recovery.
- Compare Terraform with existing Bicep knowledge without replacing the Terraform learning objective.

### GitOps and Argo CD

- Separate CI (build, test, scan, publish) from CD (reconcile desired deployment state).
- Install Argo CD in a lab; connect a Git repository and deploy a Helm-based application.
- Study sync, health, drift, reconciliation, manual versus automated sync and rollback via Git.
- Practice environment promotion and secure repository access.

**Exit criteria:** Rebuild an AKS environment reproducibly from version-controlled Terraform and deploy an application through GitOps, with documented identity, networking and storage choices.

### Application and data architecture (new workstream)

- PostgreSQL: SQL CRUD, joins, aggregation, constraints, normalization, transactions, indexes, EXPLAIN, migrations, pooling and backup/restore. Model tenants, organizational hierarchies, permissions and inventory.
- MongoDB: collections, embedded versus referenced documents, aggregation, indexes, schema evolution, replica sets and introductory sharding concepts. Store flexible device metadata and health observations.
- Redis: background job queue, cache TTLs, retries and worker recovery. Distinguish cache from authoritative data.
- Python/FastAPI: implement inventory endpoints, validation, authorization, database access and health-check workers. Test tenant isolation and migrations. C#/.NET is an optional later comparison, not a replacement for the existing Python workload.
- Deploy small local stateful workloads first; evaluate resource usage, persistent storage, secrets and recovery before moving to AKS.

**Additional exit criteria:** Demonstrate an API backed by PostgreSQL and MongoDB, a Redis-backed health job, cross-tenant access denial, query/index analysis and successful backup/restore. Record actual results.

## February 2027 — Reliability, observability and progressive delivery

- Prometheus metrics and PromQL; Grafana dashboards; logs and introductory distributed tracing/OpenTelemetry.
- Define meaningful SLIs, SLOs and error budgets; create actionable alerts and runbooks.
- Troubleshoot CrashLoopBackOff, pending pods, image pulls, DNS failures, failed probes, resource pressure and rollout failures.
- Practice horizontal pod autoscaling, node scaling, disruption budgets and failure recovery.
- Introduce Argo Rollouts: canary and blue/green strategies, health analysis, promotion and automated rollback.
- Practice failed releases in a disposable environment; verify that rollback actually restores service.
- Explore multiple clusters, environment/region separation, blast radius, upgrade strategies and cross-cluster deployment coordination.
- Security: image/dependency scanning, RBAC, network policy, secrets, admission controls and auditability.

**Exit criteria:** Demonstrate a monitored application, intentionally introduce a failure, detect it through telemetry, diagnose it and recover using a documented procedure. Demonstrate a progressive rollout with a failed health check and rollback.

### Event-driven architecture and distributed systems (new workstream)

- Kafka: topics, partitions, keys, producers, consumers, consumer groups, offsets, ordering, retention and replay.
- Define versioned inventory, health and Reaper lifecycle events. Use a PostgreSQL transactional outbox where reliable publication is required; implement idempotent consumers, bounded retries and dead-letter handling.
- Explore eventual consistency, duplicate delivery, backpressure, partial failures and recovery. Compare Kafka event streaming with Redis job queuing.
- Add unit, integration, contract, end-to-end and regression tests. Measure throughput, latency, error rates, consumer lag and queue depth. Run bounded load, performance and chaos exercises in disposable environments.
- Practice worker termination, broker interruption, database unavailability and restore; document expected behavior and actual recovery. No production-scale claims from local exercises.

**Additional exit criteria:** Demonstrate an event flowing from producer to multiple consumers, safe duplicate handling, replay and recovery from a controlled failure, with metrics and a runbook.

## March 2027 — Integrated portfolio project

Build a small but production-inspired platform, not a claim of production-scale experience.

### Proposed architecture

1. Terraform provisions Azure networking, AKS, registry and supporting identity/secrets resources.
2. GitHub Actions (and optionally a Buildkite equivalent) builds, tests, scans and publishes container images.
3. A version-controlled deployment repository contains Helm configuration and environment-specific desired state.
4. Argo CD reconciles deployments; Argo Rollouts controls progressive delivery.
5. Prometheus, Grafana and optionally Azure Monitor provide dashboards and alerts.
6. Key Vault and workload identity support secure secret access without embedding credentials in Git.
7. Runbooks, architecture diagrams, automated tests and reproducible provisioning/teardown accompany the code.
8. The reference workload remains the infrastructure inventory and health monitoring application in the root README: Python/FastAPI, PostgreSQL, MongoDB, Redis, Kafka, health workers and reporting.
9. The Reaper publishes lifecycle findings and audit outcomes; approved cleanup remains separately authorized, scoped and revalidated. Event delivery is not deletion authorization.

### Deliverables

- Public GitHub repository, with no secrets or employer-proprietary code.
- Terraform modules and example environment configurations.
- Containerized sample application, Helm chart and CI/CD definitions.
- GitOps and progressive delivery configuration.
- Dashboard examples, SLO definitions, alerts and incident/recovery demonstrations.
- README with architecture, prerequisites, deployment and cleanup instructions, tradeoffs and limitations.
- Short demonstration of a successful deployment and an intentionally failed rollout with recovery.
- Versioned relational migrations, document models, API and event contracts, tenant-isolation tests and data recovery procedures.
- Demonstration of health jobs, event replay, duplicate handling, Reaper dry-run and approved disposable-resource cleanup.
- Measured load and failure-test results, with documented limitations and architecture tradeoffs.

## Multi-cloud extension — AKS, EKS and GKE

Azure remains the primary commercial strength and first implementation. Once the Azure platform works, deploy the same application on AWS EKS and Google GKE to learn provider-specific differences. This is an extension, not a prerequisite to finishing the Azure capstone.

Compare cluster provisioning, identity, networking, registries, secrets, storage, ingress, observability, scaling, upgrades and cost. Keep application and Helm configuration portable where practical; use provider-specific Terraform modules where necessary. Do not force identical abstractions across fundamentally different services.

Cloud labs can incur charges even when idle. Establish budgets/alerts, use small temporary environments and verify teardown of clusters, disks, load balancers, public IPs and other billable resources. Budget alerts are not hard spending caps.

## Training priorities

| Topic | Priority |
|---|---|
| Kubernetes fundamentals and operations | Critical |
| Advanced Terraform | High |
| Azure / AKS | High |
| Helm, GitOps and Argo CD | High |
| Observability and reliability | High |
| Progressive delivery and rollback | High |
| PostgreSQL, SQL and data modeling | High |
| MongoDB and Redis | High |
| Kafka and distributed systems | High |
| API development and multitenancy | High |
| Load, performance and chaos testing | High |
| AWS / EKS | Medium |
| GCP / GKE | Medium |

## Progress and evidence tracking

For each lab record date, objective, commands/manifests, expected result, actual result, failure modes, troubleshooting steps, cleanup and lessons learned. Track status as not started, in progress, demonstrated independently, or needs review. Do not mark a topic complete simply because a tutorial was followed.

## Instructions for the new training conversation

Use this roadmap as context. Start by confirming the current Minikube environment and where we left off. Teach incrementally, using practical examples and explaining how each component relates to the others. I learn best by actually building and troubleshooting things. Give PowerShell-compatible commands for my Windows workstation, explain what they do, and distinguish local lab behavior from managed cloud or production behavior. Keep a running record of progress and update the roadmap as needed. Do not assume I have production Kubernetes experience. Preserve my existing Azure, Terraform, CI/CD and software engineering experience as the foundation for learning.

## Scope note

This is a consolidated roadmap, not a verbatim transcript. It combines the previously discussed December–March milestones, the earlier local Kubernetes learning sequence, advanced Terraform additions and the multi-cloud portfolio idea. Detailed exercises, exit criteria and project deliverables are practical elaborations of those discussions. Dates are targets and may shift based on mastery, job interviews, workstation stability and cloud costs.

## December 15 update — Cloud-Forge

The March capstone is named **Cloud-Forge**. Detailed local exercises are maintained in `kubernetes-fundamentals.md` alongside this roadmap. Current position: Nugget 2, Step 22 (declarative scaling and drift); Steps 19–20 demonstrated, Step 21 prediction understood but execution not explicitly confirmed.

### Engineering standards

- Explicit context and namespace for mutations; explicit profile for Minikube administration.
- Validate against the target API server, review diff, approve, apply, verify health. Diff is not a locked plan.
- Version-controlled desired state; least privilege, controlled production writes, backups and auditability.
- PowerShell state-changing functions support ShouldProcess, check native exit codes, avoid automatic variable names, and never falsely report success.
- Keep `labs/` outside production GitOps reconciliation. Avoid multiple authoritative definitions of one resource.

### Cloud-Forge Reaper

Add a lifecycle-governance component inspired by the Chef Reaper: discover resources, evaluate ownership/lifecycle labels and expiry annotations, report policy violations, and eventually remediate approved stale resources. Start with a Python or PowerShell inventory tool, then a scoped Kubernetes CronJob with least-privilege RBAC. Implement dry-run, explicit exclusions, audit logs, notifications and approval safeguards before deletion. Add metrics and inactivity evaluation (age alone does not establish inactivity); consider a controller and Azure inventory extension later. Test only on disposable resources initially. This is a planned component, not an implemented capability.

### Learning independence

December: guided fundamentals. January: instructor/mentor. February: mentor/reviewer. March: independently design and implement Cloud-Forge, using assistance for architectural review, troubleshooting and tradeoffs rather than command-by-command instruction. Advance based on demonstrated mastery, not dates alone.

Local repository: `C:\localrepo\CloudForge`. Proposed documentation location: `docs/training/`. The original roadmap above is retained; this update supplements it.

## December 17 update — scope and sequencing

The database and event-driven workstreams address recurring job requirements while preserving the original Kubernetes-first learning sequence and six project phases in the README. The current fundamentals checkpoint remains as last recorded in the companion guide; verify actual progress before resuming. New workstreams are planned, not completed. March remains a target, not a deadline: prioritize a working local integrated workload and demonstrated mastery over completing every cloud or advanced extension. Add companion lab guides for PostgreSQL, MongoDB, Redis, Kafka and distributed systems as each topic is reached. Keep the original fundamentals guide unchanged until actual progress warrants an update.
