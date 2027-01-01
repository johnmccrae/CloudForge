# CloudForge — Platform Engineering Project and Training Roadmap

**Planning baseline:** December 10, 2026  
**Updated:** December 31, 2026  
**Target:** March 2027 integrated portfolio demonstration (aspirational)  
**Repository:** `C:\localrepo\CloudForge`  
**Current release:** v0.1 — end-to-end delivery; CF-008.4d documentation pending; CF-008.5 next

## 1. Purpose and learning strategy

CloudForge is a working, production-inspired infrastructure inventory, health monitoring and lifecycle governance platform. Kubernetes is a technology we learn by building and operating CloudForge, not a prerequisite curriculum that must be completed before building it.

John brings production Azure, Terraform, Bicep, PowerShell, Bash, Ruby, Chef, GitHub Actions and Buildkite experience, including self-service infrastructure and mandatory FIPS testing for multiple teams and hundreds of contributors. Kubernetes is a developing skill; local lab evidence must not be represented as production-scale operational experience. The project supports career development in platform engineering, cloud infrastructure, GitOps, reliability and distributed systems. Keep job applications and CV work in the separate job-search conversation.

### Project-first, thin-slice delivery

Build the smallest useful end-to-end capability first. Introduce technologies when the project needs them, explore unfamiliar concepts in context, and return to the implementation after a focused investigation. The engineering cycle is **Define → Build → Explore → Verify → Document → Ship → Iterate**.

- Define a ticket with requirements, scope and observable acceptance criteria. John implements independently; do not supply commands or code preemptively. Review attempts and give hints; provide complete syntax or solutions only on explicit request. Flag destructive or security risks immediately.
- Use deliberate failures to understand behavior; verify recovery, not merely successful commands.
- Keep PowerShell-compatible commands and concise notes in OneNote; store reusable code, manifests and documentation in Git.
- Apply a 30-minute troubleshooting budget to disposable infrastructure: identify for 0–10 minutes, attempt targeted repair for 10–20, assess replacement for 20–30. Rebuild rather than continue indefinitely unless data preservation, production risk or a specific learning objective justifies further work.
- Avoid speculative fixes, repeated validation without new evidence and unrelated infrastructure work. Separate workstation instability from Kubernetes failures.
- Aim for up to 25 hours of technical work per week and approximately one hour of job searching per weekday, adjusted for interviews and other commitments. Progress is based on demonstrated mastery, not calendar deadlines.

## 2. Current implementation and evidence

| Ticket | Capability | Status / evidence |
|---|---|---|
| CF-001 | Minimal C#/.NET API | Complete; discovery, health and version endpoints |
| CF-002 | Unit, integration and acceptance tests | Complete; xUnit and Reqnroll |
| CF-003 | GitHub Actions CI | Complete; restore, build and test |
| CF-003.1 | .NET 11 migration | Complete; merged and runtime verified |
| CF-004 | Secure containerization | Complete; multi-stage image, UID/GID 10001, root-owned application files, directory mode 750 and DLL mode 640 |
| CF-005 | GHCR publication | Functional; PR validation, main publication, SHA and latest tags, digest logging; downloaded image passed 21/21 smoke checks |
| CF-006 | Kubernetes deployment | Complete; merged; two replicas, ClusterIP, EndpointSlice, internal DNS/HTTP, sampled runtime identity and permissions, commit-specific tag and successful rolling update |
| CF-007 | Ingress and DNS | Complete; merged; all three endpoints verified using cloudforge.lab.test on HTTP port 80 without port-forwarding |
| CF-008 | Automated Kubernetes delivery | In progress; Argo CD operational; Git-driven scaling and self-healing demonstrated; automated image promotion pending |
| CF-009 | End-to-end delivery and rollback | Planned; demonstrate a new application version and recovery through the selected delivery mechanism |

### CF-008 — GitOps implementation checkpoint

| Ticket | Capability | Status / evidence |
|---|---|---|
| CF-008.1 | Argo CD installation | Complete; v3.6.7, Kustomize bootstrap in source repository |
| CF-008.2a–b | Separate GitOps repository and workload manifests | Complete; SHA-1 repository created to work around observed SHA-256 ref parsing failure; destination migration merged per John |
| CF-008.2c | Application source configuration | Complete; live Application points to GitOps main and `applications/cloudforge/base` |
| CF-008.2d | Repository governance | Baseline configured; PR requirement, deletion/non-fast-forward protection; exact required checks and bypass configuration need verification |
| CF-008.3 | Initial manual synchronization | Demonstrated; application reachable; clean bootstrap reproducibility remains open |
| CF-008.4a | Automated synchronization policy | Complete; automated enabled, selfHeal true, prune false |
| CF-008.4b | Git-driven scaling | Complete; merged replicas 2 → 3, automatic reconciliation, matching Git revision |
| CF-008.4c | Self-healing | Complete; manual drift 3 → 4 corrected to 3 without new Git revision; workload convergence observed |
| CF-008.4d | Experiment documentation | Prepared; PR missing/unmerged; restore document and merge roadmap update |
| CF-008.5 | Automated cross-repository image promotion | Next; authentication and authorization design first |
| CF-008.6 | Integrated delivery verification | Planned; prove source-to-GitOps PR-to-Argo rollout path before CF-009 rollback |

Companion evidence: `docs/training/CF-008-gitops-reconciliation.md` (prepared, merge pending). December 28 final observer run measured approximately 231 ms from observed drift to configuration reconciliation and 1.311 s to workload convergence; same Git revision, three ready endpoints and no extra endpoints. These are observer intervals, not server-side latency benchmarks. Argo operation metadata identified automated initiation; controller events and managedFields provided partial attribution, not authenticated API caller proof. Preserve raw evidence separately. API audit logging, clock alignment and attribution accuracy remain follow-ups.

December 31 recovery verification: original ReplicaSet `cloudforge-api-7955f56588` reports 3 desired/current/ready/available; all seven Argo CD Pods Running and 1/1 Ready, Application Synced and Healthy, Service lists three endpoints on 8080, and HTTPS `/version` returned HTTP 200 with version 0.1.0. Direct post-recovery EndpointSlice conditions and certificate trust were not verified. Existing resource ages support state preservation. No repeat of scaling experiments required.

### Current architecture

```text
GitHub PR → compile/test → container build → smoke checks
    → merge/main validation → GHCR publication
    → reviewed GitOps manifest change (currently manual)
    → Argo CD automatic reconciliation → Kubernetes rollout

Grendel → DNS lookup (Technitium) → lab-dev:443 (HTTPS verified with certificate validation bypassed)
    → NGINX Ingress → cloudforge-api-svc → CloudForge API Pods
```

The API currently returns CloudForge identity and endpoint discovery at `/`, healthy status at `/health`, and application version `0.1.0` at `/version`. The application version is not yet evidence that the v0.1 platform release is complete.

### Lab baseline (December 24 baseline, updated December 31)

- Windows 11 Enterprise, Hyper-V, Minikube v1.39.0, Kubernetes v1.37.0, containerd 2.3.4.
- `lab-dev`: healthy single-node cluster at `172.22.100.10`; dedicated internal `CloudForge-Lab` network `172.22.100.0/24`, host gateway `172.22.100.1`, Windows NAT, Technitium DHCP/DNS. Technitium also serves the LAN at `192.168.50.223`.
- Namespace `development`; Deployment `cloudforge-api`, three replicas, Service `cloudforge-api-svc` port 80 → container port 8080. Ingress `cloudforge-api-ingress`, class `nginx`, host `cloudforge.lab.test`, prefix `/`, no rewrite. Node port 80 verified; controller also exposed via NodePort 32126 (observed, not a permanent contract).
- Technitium existing `lab.test` zone; static A record `cloudforge` → `172.22.100.10`, TTL 300. DNS configuration is external to Kubernetes; verify documentation is committed.
- Published image `ghcr.io/johnmccrae/cloudforge-api:sha-25c90cec97560f070ec92685233128cc1aeead8feb0b0334c11bcaacb3f9dea6` deployed successfully. SHA tags are a convention, not immutable digests.
- Keep experimental workloads outside application reconciliation; previous experimental workloads are not required for the current lab.
- Both Minikube profiles started successfully after host kernel faults. `lab-dev` uses Calico; its Hyper-V allocation was increased to 4 vCPU and 16 GB RAM (guest-visible sizing not independently reverified). Registry connectivity warnings and workstation instability remain open; do not repair the unrelated profile as a prerequisite to v0.1.

### Demonstrated lessons and open follow-ups

An incorrect image tag (missing `sha-`) caused ImagePullBackOff and exceeded the rollout progress deadline. With two desired replicas and default rolling-update settings, the old two ready replicas remained; correcting the tag created a new ReplicaSet and replaced both Pods. EndpointSlice membership updated to the new Pod IPs. Continuous availability was not measured during the failure. Server-side dry-run does not verify registry image existence. A local port conflict was resolved by stopping an old application instance. GHCR initially denied a pull but subsequently succeeded; cause not established.

CF-005 follow-ups: isolate package-write permissions from ordinary validation where practical; explicitly verify nonzero process exit code on failed smoke tests. CF-006 follow-ups: enforce Kubernetes securityContext, add probes and resource controls, choose explicit image pull policy and digest-based references. Current filesystem checks sampled a replica, not every Pod. TLS, certificate management and a maintained production ingress/Gateway API choice remain deferred. The lab is not highly available.

## 3. Repository organization

| Path | Responsibility |
|---|---|
| `src/CloudForge.Api/` | Current C# API; future application components |
| `tests/` | Unit, integration, acceptance and container smoke tests |
| `.github/workflows/` | CI and publication; future delivery integration |
| `deploy/kubernetes/` | Legacy workload manifests; source cleanup PR outstanding; no longer authoritative |
| `labs/kubernetes/` | Experimental manifests and learning exercises |
| `helm/` | Future application packaging and environment values |
| `gitops/argocd/` | Argo CD bootstrap and separate Application definition (`applications/cloudforge.yaml`) |
| `monitoring/` | Future metrics, dashboards and alert rules |
| `terraform/` | Future infrastructure modules and environments |
| `docs/training/` | Roadmap and companion learning guides |
| `docs/` | Architecture decisions, runbooks and deployment documentation |

CloudForge-GitOps (`C:\localrepo\CloudForge-GitOps`, SHA-1) owns workload desired state in `applications/cloudforge/base`; CloudForge (SHA-256) owns application source, CI and Argo bootstrap. Retire duplicate workload manifests through a separate reviewed cleanup PR after checking references. Do not remove Argo bootstrap or Application definitions. Retain other existing directories; do not populate empty scaffolding prematurely. When Helm or GitOps becomes authoritative, avoid multiple independent definitions of the same resource. Review the root README for consistency; it was not supplied for this revision.

## 4. Release roadmap

The release sequence replaces the old calendar-first ordering. Dates remain flexible. Each release should produce working software, verification evidence, documented limitations and a reproducible path from Git. The following release boundaries are planning proposals, not fixed commitments.

### v0.1 — End-to-end application delivery (in progress)

Complete CF-008 and CF-009. Argo CD is the selected pull-based delivery mechanism. CI validates and publishes the exact tested image; automation proposes a GitOps image update via PR, human review governs merge, and Argo CD reconciles the approved revision without CI cluster credentials. The current Application uses the default project; narrower source/destination authorization remains a hardening task. Plain YAML remains the workload format; Helm and multi-environment promotion can follow.

**CF-008.5a — Authentication and authorization:** propose a cross-repository identity, minimum permissions, credential storage and lifetime, repository scope and protection against PR governance bypass. Review the design before implementation. No authentication mechanism selected yet.

**CF-008.5 implementation acceptance:** only a successfully tested and published image is eligible; verify registry existence and record source revision and image digest. Create or update a controlled GitOps branch and PR, change only the intended image reference, handle retries and concurrent promotions safely, avoid recursive triggers, and never commit credentials or directly deploy from CI. Validate the PR and require approved merge. Exact implementation subdivisions are to be agreed during review.

**CF-008.6 / CF-009:** demonstrate the integrated delivery path, then failure handling and rollback through Git to a known-good artifact. Verify Argo sync, rollout, ready endpoints and stable hostname response. Keep private Kubernetes API inaccessible from the internet.

**Exit criteria:** A source change passes CI, produces a published artifact, triggers automated deployment, and exposes a verifiably new version at the stable hostname. Demonstrate failure handling and rollback to a known-good artifact, with evidence and reproducible instructions. No manual deployment actions in the normal delivery path.

### v0.2 — Production-style deployment practices

Introduce readiness/liveness/startup probes, CPU/memory requests and limits, non-root securityContext, read-only root filesystem where compatible, dropped capabilities, configuration and secrets, service accounts/RBAC, namespace isolation and network policies. Learn Helm charts, values, upgrades and rollbacks; compare introductory Kustomize. Practice rolling updates, HPA, disruption budgets, Argo Rollouts canary and blue/green delivery, health analysis and controlled promotion. Add image/dependency scanning, SBOMs, admission controls and auditability. Explore TLS, certificate management, mTLS and workload identity; consider cert-manager and service mesh tradeoffs without making them mandatory.

**Exit criteria:** Deploy a configurable, resource-bounded workload; verify probes and security controls, demonstrate a failed progressive release and recovery, and document policy and packaging decisions.

### v0.3 — Observability and reliability

Instrument CloudForge with meaningful metrics, Prometheus/PromQL, Grafana, centralized logs and introductory OpenTelemetry tracing. Define SLIs, SLOs and error budgets; create actionable alerts and runbooks. Diagnose image pulls, pending Pods, CrashLoopBackOff, DNS, failed probes, resource pressure and rollout failures. Establish baseline latency, throughput and error measurements for later distributed workloads.

**Exit criteria:** Detect a controlled application failure using telemetry, diagnose it, restore service and document actual recovery and measurement limitations.

### v0.4 — PostgreSQL and persistent storage

Build an inventory API backed by PostgreSQL. Learn SQL CRUD, joins, aggregation, normalization, constraints, transactions, indexes, EXPLAIN, migrations, pooling and backup/restore. Model tenants, organizational hierarchies, permissions and inventory. Introduce PVs, PVCs, StorageClasses, StatefulSets, mounted configuration and secrets; verify persistence across Pod replacement. Start with disposable local data and measure resource use before cloud deployment.

**Exit criteria:** Versioned migrations, tested inventory CRUD and tenant isolation, query/index analysis, persistent data after replacement and a demonstrated backup/restore.

### v0.5 — MongoDB, Redis, Kafka and distributed systems

Use MongoDB for flexible device metadata and health observations; study embedded versus referenced documents, aggregation, indexes, schema evolution, replica sets and introductory sharding. Use Redis for health-job queues and caching, TTLs, retries and worker recovery; distinguish cache from authoritative data. Kafka: topics, partitions, keys, producers, consumers, groups, offsets, ordering, retention and replay. Define versioned inventory, health and Reaper lifecycle events. Use a PostgreSQL transactional outbox where reliable publication is required, idempotent consumers, bounded retries and dead-letter handling. Explore eventual consistency, duplicate delivery, backpressure and partial failures; compare streaming and job queues.

Current API implementation is C#/.NET. Preserve Python/FastAPI as a learning objective through a small service or worker, including validation, authorization and database access; its exact role is not yet selected. Add unit, integration, contract, end-to-end and regression tests. Measure consumer lag, queue depth, latency, throughput and errors; run bounded load and failure exercises with worker termination, broker interruption and database unavailability.

**Exit criteria:** Demonstrate PostgreSQL/MongoDB-backed functionality, a Redis health job, cross-tenant denial, event delivery to multiple consumers, duplicate handling, replay and controlled recovery with metrics and runbooks. Verify data recovery.

### v0.6 — Kubernetes Reaper and lifecycle governance

Build the Reaper described in section 5. Start with inventory and dry-run, then a scoped CronJob and separately authorized cleanup. Integrate lifecycle events, metrics and audit reporting with the platform.

**Exit criteria:** Demonstrate policy findings, protected-resource exclusions, dry-run and approved disposable-resource cleanup; prove race-safe deletion, RBAC denial and auditable outcomes.

### v0.7 — Multi-node Kubernetes and availability

Revisit multi-node provisioning when needed. Study scheduling, affinity/anti-affinity, topology spread, node failure, scaling, disruption budgets, upgrades and recovery. Explore MetalLB, external load balancing, HAProxy/Keepalived and Gateway API where appropriate. Distinguish VM/node redundancy from physical host redundancy. Compare multi-cluster and environment/region separation, blast radius and deployment coordination.

**Exit criteria:** Demonstrate workload placement, controlled node failure and recovery, stable service access and documented availability limits. Do not claim host-level HA from multiple VMs on one workstation.

### v0.8 — Terraform and Proxmox infrastructure provisioning

Build reusable modules, inputs/outputs, provider configuration and version constraints; remote state, locking, secure access and recovery; separate environment state and promotion; plan/apply review, drift detection, imports and moved blocks; dependencies, lifecycle, replacement and safe destruction. Provision reproducible Proxmox lab infrastructure when hardware is available; explore cloud-init and cluster bootstrap. Compare Terraform with existing Bicep experience without replacing Terraform objectives.

**Exit criteria:** Rebuild a disposable environment from version-controlled infrastructure, demonstrate state/drift recovery and safe teardown, and document dependencies and tradeoffs.

### v0.9 — Azure AKS and cloud identity

Provision Azure networking, AKS, node pools, ACR and supporting resources through reusable Terraform modules. Explore Entra ID, workload identity, Key Vault, least privilege, storage, ingress, scaling, upgrades and Azure Monitor. Deploy through Helm/GitOps and practice environment promotion. Record cost and recovery decisions. Azure remains the primary cloud implementation.

**Exit criteria:** Reproducibly provision and tear down AKS, deploy CloudForge through GitOps, demonstrate secure secret access without embedded credentials, and document networking, identity, storage and costs.

### v1.0 — Integrated portfolio demonstration

Integrate application, data services, Reaper, infrastructure, CI/CD, progressive delivery, observability and security into a coherent production-inspired reference implementation. Prioritize a working local integrated workload over rushing every cloud extension to meet March.

**Exit criteria and deliverables:** Public repository without secrets or employer-proprietary code; reusable Terraform and environment examples; containerized application and Helm charts; CI/CD (optional Buildkite equivalent), GitOps and rollout configuration; dashboards, SLOs, alerts and incident runbooks; architecture diagrams, prerequisites, deployment and cleanup instructions; versioned data models/migrations, API/event contracts and tenant isolation tests; successful and failed release demonstrations, backup/restore, health jobs, event replay, Reaper dry-run and approved cleanup; measured load/failure results and explicit limitations.

### Multi-cloud extension — AWS EKS and Google GKE

After Azure works, deploy the same application on EKS and GKE. Compare provisioning, identity, networking, registries, secrets, storage, ingress, observability, scaling, upgrades and cost. Keep application and Helm configuration portable where practical; use provider-specific Terraform modules rather than forcing identical abstractions. AWS and GCP are medium-priority extensions, not prerequisites for the Azure capstone. Set budgets/alerts, use small temporary environments and verify teardown of disks, load balancers, IPs and other billable resources. Budget alerts are not hard spending caps.

## 5. Reaper design and safety contract

**Discover by labels. Evaluate by annotations. Identify by UID. Delete with preconditions.**

Inspired by the Chef Reaper, discover ownership/lifecycle metadata, evaluate expiry and protection, report policy violations and eventually remediate approved stale resources. Start with Python or PowerShell inventory; progress to a Kubernetes CronJob with scoped least-privilege RBAC. Add explicit exclusions, notifications, audit logs, metrics, approvals and inactivity evaluation (age alone does not prove inactivity). Consider a controller and Azure inventory extension later.

Capture resource UID and resourceVersion during evaluation. Revalidate before mutation and use server-side DELETE preconditions for UID and resourceVersion; skip and audit conflicts. Never rely on names or labels alone for deletion. Respect ownerReferences and controller ownership; do not delete related resources merely because labels match. Missing or malformed policy metadata fails closed. Protection overrides expiry. Test replacement races, policy changes, authorization failures and exclusions using disposable resources. Event delivery is not deletion authorization. Reaper remains planned, not implemented.

## 6. Engineering standards and evidence

- Explicit kubectl context and namespace for mutations; explicit Minikube profile for administration. Profiles manage infrastructure; contexts select cluster/user/default namespace, not a security boundary.
- Validate against the target API server, review diff, approve, apply and verify health. Diff is not a locked plan; dry-run does not prove runtime success.
- Version-controlled desired state, least privilege, controlled production writes, backups and auditability. Never commit secrets. Keep labs outside application GitOps reconciliation.
- PowerShell state-changing functions support ShouldProcess, check native exit codes, avoid automatic variable names and never falsely report success.
- Record date, objective, commands/manifests, expected and actual results, failures, recovery, cleanup and lessons. Distinguish not started, in progress, independently demonstrated and needs review.
- Preserve the companion `kubernetes-fundamentals.md` and add data/distributed-system guides when reached. Do not mark unverified exercises complete. Prior fundamentals include architecture, profiles/contexts, namespaces, labels/selectors, Deployment/ReplicaSet/Pod relationships, scaling, drift, Services, DNS, EndpointSlices, logs and rolling updates. Sidecars, storage, advanced security and multi-node operations remain areas for further practice.

## 7. Handoff and next action

First establish the local CloudForge repository state without discarding work. Restore the companion experiment document and submit the CF-008.4d documentation PR with this roadmap; mark documentation complete only after merge. Keep legacy manifest cleanup separate. Then resume CF-008.5a authentication design. Use the working lab-dev cluster; do not repeat the fundamentals curriculum or scaling experiments. Give requirements and acceptance criteria first, allow independent implementation, explain unfamiliar concepts on demand and review evidence together.

Open infrastructure follow-ups: clean Argo CD server-side bootstrap (prior ownership conflicts and transport failures), repeatable recovery/bootstrap, registry connectivity warning, workstation RAM stability, and Minikube sizing/profile mismatch. Keep these separate from normal delivery work unless they block progress.

This roadmap supersedes the December 24 baseline and preserves the original technical scope and release sequence. March 2027 remains aspirational; the exact Python component and future release boundaries remain flexible. Repository state and PR merges are based on reported evidence, not a live repository inspection.
