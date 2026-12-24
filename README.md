
# CloudForge — Cloud-Native Infrastructure Platform

**Updated:** December 17, 2026

## Overview

CloudForge is a hands-on engineering project designed to demonstrate the architecture, development, deployment, security, and operation of a production-oriented cloud-native infrastructure platform.

Using an infrastructure inventory and health monitoring application as its reference workload, CloudForge explores how modern platform engineering teams deliver secure, reliable, scalable, and self-service infrastructure capabilities to software developers.

The platform incorporates Kubernetes, Python, Docker, Terraform, Helm, GitHub Actions, Argo CD, Prometheus, Grafana, Microsoft Azure, PostgreSQL, MongoDB, Redis, and Apache Kafka.

## Engineering Objectives

- Infrastructure as Code and repeatable environment provisioning.
- Containerized microservices and distributed application architecture.
- Automated CI/CD and GitOps-driven deployments.
- Infrastructure security, identity, and secrets management.
- Application scalability, resilience, and high availability.
- Observability, monitoring, alerting, and operational troubleshooting.
- Developer enablement and self-service infrastructure.
- Relational and document data modeling, tenant isolation, and event-driven services.
- Distributed systems reliability, data recovery, and load, performance and chaos testing.
- Resource lifecycle governance through the CloudForge Reaper.

## Technology Stack

| Technology | Purpose |
|---|---|
| Kubernetes | Container orchestration and platform operations |
| Minikube | Local Kubernetes development and testing |
| Python | Application development and infrastructure tooling |
| FastAPI | REST API development |
| PostgreSQL | Authoritative inventory, organization hierarchy, permissions and transactions |
| MongoDB | Flexible device metadata and health observations |
| Apache Kafka | Durable lifecycle and health event streaming |
| Redis | Background job queuing and disposable caching |
| Docker | Application containerization |
| Terraform | Infrastructure as Code |
| Helm | Kubernetes application packaging |
| GitHub Actions | Continuous integration and automated testing |
| Argo CD | GitOps and continuous delivery |
| Prometheus | Metrics collection and alerting |
| Grafana | Operational dashboards and visualization |
| Microsoft Azure | Cloud infrastructure |
| Azure Kubernetes Service | Managed Kubernetes |
| Azure Container Registry | Container image management |
| Azure Key Vault | Secure secrets management |

## Project Evolution

CloudForge will evolve incrementally from a local Kubernetes development environment into a fully automated, observable, and production-oriented Azure Kubernetes Service (AKS) platform.

Development is organized into six phases:

1. Kubernetes fundamentals.
2. Application architecture.
3. Production reliability.
4. Deployment automation.
5. Azure and Terraform infrastructure.
6. Production operations and observability.

Each phase introduces additional capabilities while building upon the architecture established in previous phases. See [training roadmap](docs/training/roadmap.md) for milestones and [Kubernetes fundamentals](docs/training/kubernetes-fundamentals.md) for the current lab sequence.

The six phases remain intact. Introduce persistent storage in phase 1; PostgreSQL, MongoDB, Redis and API integration in phase 2; Kafka, recovery and resilience testing in phase 3; automated integration tests and deployment in phase 4; Azure infrastructure in phase 5; and integrated monitoring and operational demonstrations in phase 6.

## Engineering Principles

- Automation over manual intervention.
- Declarative configuration and desired-state management.
- Repeatable and idempotent infrastructure operations.
- Security by design.
- Observability by default.
- Resilience through deliberate failure testing.
- Clear documentation and architectural accountability.
- Continuous improvement through iterative development.

## Project Status

**Status:** Active development

**Project initiated:** December 2026

CloudForge is an evolving engineering project. Features and technologies described in this document represent the target architecture and will be implemented incrementally throughout the development lifecycle.


## Target Platform Architecture

```mermaid
flowchart TD
    DEV[Software Developers] --> GHA[GitHub Actions]

    GHA -->|Build, Test, Scan, Publish| CR[Container Registry]
    GHA -->|Update Desired State| GIT[GitOps Repository]

    subgraph K8S["Kubernetes - Minikube / Azure AKS"]
        ARGO[Argo CD]

        subgraph DEVENV[Development Namespace]
            D1[Application Pods]
        end

        subgraph STAGE[Staging Namespace]
            S1[Application Pods]
        end

        subgraph PROD[Production Namespace]
            P1[Application Pods]
        end

        ARGO --> D1
        ARGO --> S1
        ARGO --> P1

        MON[Prometheus / Grafana / Logging / Alerts]

        D1 -.-> MON
        S1 -.-> MON
        P1 -.-> MON
    end

    GIT --> ARGO

    CR -.-> D1
    CR -.-> S1
    CR -.-> P1

    TF[Terraform - Infrastructure as Code]

    TF -->|Provision Cloud Infrastructure| K8S
    TF -->|Provision Registry| CR
```

## Target Application Architecture

```mermaid
flowchart TD
    WEB[Web Dashboard] --> API[Inventory API - Python / FastAPI]
    API --> DB[(PostgreSQL - Authoritative Inventory)]
    API --> REDIS[(Redis - Job Queue and Cache)]
    API --> MONGO[(MongoDB - Device Metadata)]
    REDIS --> WORKER[Health Worker - Python]
    WORKER -->|Health Checks| DEVICES[Infrastructure Devices]
    WORKER -->|Observations| MONGO
    WORKER -->|Health Events| KAFKA[(Apache Kafka)]
    DB --> OUTBOX[Transactional Outbox Relay]
    OUTBOX --> KAFKA
    REAPER[CloudForge Reaper - CronJob] -->|Lifecycle Findings| KAFKA
    KAFKA --> AUDIT[Audit Consumer]
    KAFKA --> NOTIFY[Notification Consumer]
    AUDIT --> DB
    REPORT[Scheduled Reporting - CronJob] --> DB
    REPORT --> MONGO
```

### Data and event responsibilities

- PostgreSQL owns organizations, parent-child organizational units, resource identities, authorization relationships and audit records. Practice constraints, joins, transactions, migrations, indexing and query plans.
- MongoDB stores flexible device configuration metadata and health observations keyed by tenant and resource identity. Practice document modeling, aggregation, indexing and schema evolution. Avoid duplicating authoritative permissions.
- Redis remains the health-check job queue and optional cache; cached data is disposable. Kafka is for durable, replayable domain events, not a replacement for every job queue.
- Kafka carries versioned inventory, health and lifecycle events. Use a transactional outbox for PostgreSQL changes that must publish events reliably, idempotent consumers, bounded retries and dead-letter handling. Do not assume exactly-once processing across databases.
- Enforce tenant authorization at API and consumer boundaries; test cross-tenant access denial. Use scoped credentials, network policies and secret management. Define retention and backup/restore procedures for stateful components.

### CloudForge Reaper

Start with inventory and dry-run reporting, then a scoped Kubernetes CronJob. Evaluate ownership, lifecycle and expiry metadata, publish findings and audit outcomes. Require explicit approval and protection checks before any deletion; revalidate resource identity and eligibility immediately before acting. Kafka events alone must never authorize deletion. Test on disposable resources only.

### Reliability and verification

Build unit, integration, API/event contract and end-to-end tests. Measure latency, throughput, error rates, queue depth and consumer lag; exercise database restore, duplicate events, worker failure, broker interruption and recovery. Add load and bounded chaos tests in disposable environments. Start with small local instances; replication and managed cloud deployment are later exercises, subject to resources and cost. These are target capabilities, not claims of completed implementation or production-scale experience.
