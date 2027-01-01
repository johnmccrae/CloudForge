# CF-008 — GitOps reconciliation and self-healing

**Experiment date:** December 27–28, 2026  
**Scope:** CF-008.4a–CF-008.4d  
**Status:** Implementation and experimental acceptance complete; documentation pending PR review and merge.

## 1. Objective

Demonstrate that Git is the authoritative desired state for CloudForge, that approved Git changes are automatically reconciled into Kubernetes, and that unauthorized or accidental live configuration drift is corrected without a new Git commit or manual synchronization. Establish observable, attributable evidence of the complete recovery process, not merely its final state.

## 2. Architecture

| Component | Responsibility |
|---|---|
| CloudForge | Application source, tests, CI, container build, Argo CD bootstrap and Application definition |
| CloudForge-GitOps | Declarative workload manifests and deployment history |
| GitHub Actions | Build, test and publish container images to GHCR |
| Argo CD | Compare Git desired state with live Kubernetes resources and reconcile differences |
| Kubernetes | Execute workload reconciliation through Deployment, ReplicaSet, Pod and EndpointSlice controllers |

The source repository uses SHA-256 Git object IDs. The separate GitOps repository uses SHA-1 as a compatibility concession: Argo CD v3.6.7 failed to parse refs from the SHA-256 repository even though native Git in the repository server could list them. Revisit this concession when compatibility is demonstrated. The precise upstream implementation defect was not independently verified.

### Environment

| Property | Value |
|---|---|
| Source checkout | `C:\localrepo\CloudForge` |
| GitOps checkout | `C:\localrepo\CloudForge-GitOps` |
| Kubernetes context / Minikube profile | `lab-dev` |
| Runtime environment | Windows, Hyper-V, Minikube, Calico CNI, Technitium DNS |
| Argo CD version | v3.6.7 |
| Argo CD namespace / Application | `argocd` / `cloudforge` |
| Destination namespace | `development` |
| Deployment | `cloudforge-api` |
| ReplicaSet | `cloudforge-api-7955f56588` |
| Service | `cloudforge-api-svc` |
| Ingress hostname | `cloudforge.lab.test` |

Argo CD installation is defined through Kustomize in `gitops/argocd` in the source repository. The Application definition is separate, at `gitops/argocd/applications/cloudforge.yaml`. Workload manifests reside in `applications/cloudforge/base` in CloudForge-GitOps. The Application definition is not itself managed by this Application; changing it in Git does not automatically update the live Application CR.

## 3. CF-008.4a — Automated synchronization policy

The live Application was verified to use the following specification (relevant excerpt):

```yaml
spec:
  project: default
  source:
    repoURL: https://github.com/johnmccrae/CloudForge-GitOps.git
    targetRevision: main
    path: applications/cloudforge/base
  destination:
    server: https://kubernetes.default.svc
    namespace: development
  syncPolicy:
    automated:
      enabled: true
      prune: false
      selfHeal: true
```

- **Automated synchronization:** reconcile approved changes to the tracked Git branch without manual sync.
- **Self-healing:** restore live resources that diverge from Git even when the Git revision has not changed.
- **Pruning disabled:** intentionally defer automatic deletion of resources removed from Git until deletion safeguards and lifecycle behavior are explored. This does not prevent Kubernetes controllers from deleting excess Pods during scale-down.

The policy change was merged in the source repository and the Application reapplied. Live policy and source configuration were inspected through the Kubernetes API. A manual synchronization established the baseline at revision `3094bbc0738560f04702e9f91c4ad0b07891b4bf` before testing automatic delivery.

## 4. CF-008.4b — Git-driven scaling

Change the replica count from two to three in `applications/cloudforge/base/cloudforge-api.yaml` in CloudForge-GitOps through a feature branch and pull request. Merge to main and observe Argo CD without issuing a manual synchronization or directly applying the workload manifest.

Observed result:

- GitOps main advanced to `e077d294c049cb342ed965f19d749219ec960884`.
- Argo CD synchronized to that revision.
- Deployment and existing ReplicaSet reached three desired, current and ready replicas.
- EndpointSlice `cloudforge-api-svc-bjpmq` contained three ready targets on TCP port 8080.
- The existing ReplicaSet was retained because replica scaling did not change the Pod template.

The local GitOps main checkout was subsequently fast-forwarded and its revision compared with the synchronized revision. This established the Git-controlled three-replica baseline.

## 5. CF-008.4c — Self-healing experiment

### Hypothesis and method

A deliberate live change from three to four replicas should be detected and reversed by Argo CD without changing Git. The fourth Pod, if created, should eventually disappear and the Service should converge to the original three ready targets.

The manual scale operation is an intentional exception to the rule against modifying GitOps-managed workloads directly:

```powershell
kubectl scale --context=lab-dev -n development deployment/cloudforge-api --replicas=4
```

Start observation before injecting drift. Do not manually synchronize Argo CD during the experiment. Capture baseline and final Git revisions, a new successful synchronization operation, its initiator, Deployment and ReplicaSet replica counts, Pod lifecycle, and EndpointSlice targets. Require observed drift before declaring success; a healthy baseline alone is not a successful experiment.

### Observer development

Initial polling missed the transient fourth replica because reconciliation completed between observations. A PowerShell observer evolved into a list-watch implementation using Kubernetes API collection resource versions and resource-specific watch streams. It maintains snapshots and records property transitions rather than relying on repeated formatted CLI output.

The observer tracks Application, Deployment, ReplicaSet, Pod and EndpointSlice state. It distinguishes synchronization progress, successful synchronization, configuration agreement and health. It also separates configuration restoration from full workload convergence.

The script is maintained separately in the author's PowerShell collection (`Kubernetes/get-replicas.ps1`, `Watch-CloudForgeSync`). Its eventual migration into Florigon.Kubernetes is a separate work item. This document does not imply that the latest script is committed to CloudForge or that its implementation has been independently tested.

### Measured results

All intervals below are measured from the observer's first detection of replica drift, not from an authoritative server-side request timestamp. The first two runs were earlier iterations of the observer; the final run added attribution evidence.

| Milestone | 12:17 run | 12:52 run | 13:02 run |
|---|---:|---:|---:|
| Configuration restored (desired replicas 4 → 3) | 392 ms | 373 ms | 231 ms |
| Full recovery / temporary Pod removal observed (approx.) | 1,844 ms | 1,522 ms | 1,311 ms |

These are three lab observations, not a performance benchmark or production SLO. Independent watch streams may deliver changes in different orders from server execution.

### Final run — December 28, 2026, 13:02 Pacific

| Measurement | Observed result |
|---|---|
| Experiment start | 2026-12-28T13:02:32.0426712-08:00 |
| Drift detected | 2026-12-28T13:02:35.9516510-08:00 |
| Configuration reconciled | 2026-12-28T13:02:36.1824294-08:00 |
| Workload converged | 2026-12-28T13:02:37.2624179-08:00 |
| Experiment finished | 2026-12-28T13:02:37.2630044-08:00 |
| Total elapsed | 5.2203164 s |
| Recovery time | 1.3107669 s |
| Property changes | 73 |
| Observations | 17 |
| Watch interruptions | 0 |
| Timed out | False |
| Unmet conditions | None reported |
| Succeeded / IsConverged | True / True |

### Change attribution and causal reconstruction

The final run combines resource transitions with Argo CD operation metadata, Kubernetes controller Events and managed-fields inference. The following sequence numbers are observer-local, not global API ordering guarantees.

| Sequence | Observed action | Reported initiator | Evidence |
|---:|---|---|---|
| 8 | Deployment desired replicas 3 → 4 | kubectl.exe | Managed fields inference |
| 11 | ReplicaSet desired replicas 3 → 4 | deployment-controller | Scaling controller Event |
| 13 | Temporary Pod j7pkc added | replicaset-controller | Creation controller Event |
| 19 | New synchronization running | Argo CD automation | operation.initiatedBy |
| 20 | Application OutOfSync / Progressing | argocd-application-controller | Managed fields inference |
| 21 | Deployment desired replicas 4 → 3 | argocd-controller | Managed fields inference |
| 22 | ReplicaSet desired replicas 4 → 3 | deployment-controller | Scaling controller Event |
| 23 | Synchronization succeeded | Argo CD automation | operation.initiatedBy |
| 30 | Temporary Pod deletion requested | replicaset-controller | Deletion controller Event |
| 31–32 | Application Synced / Healthy | argocd-application-controller | Managed fields inference |
| 39 | Additional endpoint removed | kube-controller-manager | Managed fields inference |
| 43 | Temporary Pod deletion observed | replicaset-controller | Correlated deletion controller Event |

The fourth Pod briefly became Running and Ready while already marked for deletion. An additional endpoint appeared and disappeared. This does not prove the Pod served traffic. The container subsequently reported Error; the exit cause was not established. A deletion Event identifies the reported deletion request, not necessarily the actor that finalized removal.

### Acceptance evidence

| Criterion | Final result |
|---|---|
| New automated synchronization | SyncInitiator: Argo CD automation |
| New successful operation | Succeeded; finished 2026-12-28T21:02:37Z (previous finish 20:52:22Z) |
| Application synchronization and health | Synced / Healthy |
| Git revision unchanged | Initial and final `e077d294c049cb342ed965f19d749219ec960884` |
| Deployment desired/current/ready | 3/3/3 |
| ReplicaSet desired/current/ready | 3/3/3 |
| EndpointSlice | Three ready target UIDs; zero other endpoints |
| Final Pods | Three Running, Ready; no deletion timestamps |
| Temporary Pod | `cloudforge-api-7955f56588-j7pkc` observed Deleted |

The three surviving Pods were `cloudforge-api-7955f56588-2fgmn`, `cloudforge-api-7955f56588-j5t28`, and `cloudforge-api-7955f56588-rt7z6`. The final EndpointSlice ready target UIDs were `1239bbb0-ff27-4d4b-856f-d530b6ccd540`, `b76410bb-6054-443d-88d7-f9312d99e76a`, and `a361a6dd-0744-4696-bfbe-3a94c47a6103`, consistent with the previously recorded surviving Pod identities. The final printed Pod table did not independently repeat the UIDs.

**Conclusion:** CF-008.4c passed. Git remained unchanged, Argo CD initiated a new successful automated synchronization, and the workload returned to the three-replica baseline.

## 6. Engineering lessons

### Continuous reconciliation versus deployment

CI/CD delivers a new artifact or desired configuration. GitOps additionally maintains that configuration through continuous reconciliation. Kubernetes controllers independently reconcile the workload hierarchy. Argo CD reporting Healthy does not imply that every transient resource has already disappeared; this experiment explicitly waits for full workload convergence.

### List-watch and resource identity

Polling can miss short-lived resources. List-watch establishes an initial inventory and follows subsequent changes from a collection resource version. Resource versions are opaque tokens, not timestamps or globally comparable sequence numbers. Reconnect handling must account for expired resource versions and possible observation gaps. A newly discovered resource is not necessarily newly created; a missing resource in a failed query is not proof of deletion.

Use UIDs for resource identity and owner references for ownership. Names can be reused. Labels are useful for discovery but are not proof of ownership. Distinguish deletion requested, terminating and observed deleted. A deletion timestamp is not the actual time of final removal.

### Time and measurement

Preserve observer timestamps separately from resource-provided timestamps. Use offset-aware timestamps and normalize instants for comparison; use a monotonic stopwatch for elapsed durations. Resource timestamps may have lower precision and different clock sources. The observer recorded some server timestamps later than their corresponding local observation times, indicating a clock/precision discrepancy that requires investigation. Do not infer exact clock skew or server execution duration from this alone.

### Attribution is a first-class requirement

Every automated infrastructure change should be traceable to an actor, operation and reason where evidence permits. Keep attribution provenance and confidence alongside each change. Unknown is preferable to a fabricated identity.

| Evidence | Appropriate interpretation |
|---|---|
| Kubernetes API audit records | Authenticated API caller and requested operation, subject to audit policy and available records |
| Argo CD operation metadata | Reported synchronization initiator for the specific operation |
| Kubernetes Events | Controller-reported actions; corroborating evidence, not a complete audit history |
| managedFields | Field management clues; not proof of the authenticated caller or a complete change history |

The final output contains an `ApiCaller` column, but it is empty. No authenticated API caller attribution was demonstrated. The inferred Calico attribution for Pod phase and readiness is suspicious because those fields are normally reported by kubelet. Validate exact field-path and subresource matching before trusting that inference. Likewise, do not attribute the clearing of previous operation state to a new operation without checking the metadata belongs to that operation.

## 7. Follow-up technical debt

These items do not block the demonstrated self-healing acceptance criteria:

- Configure and exercise Kubernetes API auditing with an appropriate policy, retention, access controls and redaction. Correlate authenticated caller, verb, resource UID and operation evidence where available.
- Validate managed-fields attribution against specific changed fields, subresources and audit records. Preserve uncertainty and distinguish reported initiator, field manager, API caller and causal trigger.
- Test manual Argo CD synchronization and username capture separately; only automated initiation was demonstrated here.
- Investigate clock alignment and timestamp precision across the workstation and cluster.
- Exercise watch interruption, expired resource version recovery, relisting, replacement UIDs and false-positive prevention. Zero interruptions in the final run does not prove reconnect correctness.
- Preserve experiment identifiers, resource UIDs, event types and timestamp provenance in exported evidence; add automated tests when extracting the observer into Florigon.Kubernetes.
- Resolve prior Argo CD bootstrap server-side apply ownership conflicts and verify reproducible installation. Runtime recovery was successful, but the earlier bootstrap was not clean.
- Revisit SHA-256 GitOps compatibility, automatic pruning safeguards and production-style application health probes.

## 8. CF-008.4d — Documentation and merge checklist

Suggested location: `docs/training/CF-008-gitops-reconciliation.md` in CloudForge. Follow existing repository conventions if they differ.

- [x] Record repository responsibilities and synchronization policy.
- [x] Record Git-driven scaling and self-healing results.
- [x] Record measured recovery, final state, attribution and evidence limitations.
- [x] Record lessons and technical debt.
- [ ] Review and preserve sanitized raw experiment evidence alongside this document, if appropriate. Suggested location: `docs/training/evidence/CF-008.4c/`.
- [ ] Update the existing roadmap to reflect CF-008.4a–c completion and CF-008.4d completion upon merge.
- [ ] Review and merge documentation-only PR in CloudForge. Do not change application code or GitOps workload configuration for this ticket.

Evidence basis: reported lab operations and captured observer output from December 27–28, including the final 13:02 experiment transcript. The raw transcript is a separate artifact; this document summarizes it and does not claim it has already been committed. No independent cluster access or execution was performed in preparing this record.

## 9. Next milestone

CF-008.5 will connect source CI to the GitOps repository through automated image-promotion pull requests. CI should build, test and publish the image, propose a manifest change in GitOps, and leave deployment reconciliation to Argo CD after review and merge. CI should not require Kubernetes deployment credentials. CF-008.6 will verify the complete delivery path, followed by CF-009 rollback and reproducibility for the v0.1 milestone.
