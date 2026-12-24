# Cloud-Forge — Kubernetes fundamentals lab guide

**Updated:** December 15, 2026  
**Companion:** [Training roadmap](roadmap.md)  
**You are here:** Nugget 2, Step 22. Steps 19–20 confirmed complete; Step 21 prediction correct, execution not explicitly confirmed. Finish 21 if needed, then 22. Steps 23–26 are newly fleshed-out self-guided exercises, not completed work.

## How to use this guide

Predict the result, execute, inspect, explain, document. Work at your own pace. Run mutation commands only after reviewing the target and intended effect. Commands assume PowerShell, Minikube on Hyper-V, and the existing lab clusters. Do not replay completed creation commands indiscriminately. Use disposable workloads, not production. Record actual output and failures separately; this guide does not claim every exercise was independently demonstrated.

## Nugget 1 — Architecture and local tooling (review)

- Cluster: control plane plus nodes. API server exposes the API; etcd stores cluster state; scheduler assigns Pods to nodes; controllers reconcile desired state.
- Node: VM or physical host; kubelet and container runtime run workloads. Pod: smallest scheduling unit, contains one or more containers sharing network namespace and optionally volumes. Containers share the node kernel, not necessarily its userspace.
- Deployment defines desired application state; ReplicaSet maintains Pod count; Pod hosts containers. Service provides stable network access to selected Pods. EndpointSlices describe backends; they do not forward traffic. CoreDNS resolves service names; kube-proxy or equivalent implements Service forwarding.
- Sidecar supports the primary container; containers in a Pod share IP and must coordinate ports.
- Profile = Minikube infrastructure target. Context = kubeconfig cluster, credentials and optional namespace. Contexts are local configuration, not resources inside namespaces or security boundaries.
- Chef analogy: recipe/manifest, convergence/reconciliation, up-to-date/unchanged, updated/configured. Kubernetes continuously reconciles API state, not local files; GitOps adds Git reconciliation.

```powershell
minikube profile list
minikube profile
kubectl config get-contexts
kubectl config current-context
kubectl config view --minify
kubectl config get-clusters
kubectl --context=lab-dev get nodes -o wide
kubectl --context=lab-dev get pods -A
```

Earlier bootcamp exercise (historical workload, may no longer exist): use labels to identify a Pod rather than assume a generated name. In a separate terminal run `kubectl proxy`, then:

```powershell
kubectl get pods --show-labels
$env:POD_NAME = kubectl get pods -l app=kubernetes-bootcamp -o jsonpath='{.items[0].metadata.name}'
$url = "http://localhost:8001/api/v1/namespaces/default/pods/$($env:POD_NAME):8080/proxy/"
curl.exe -i $url
```

Explicitly select the intended context before replaying this historical example. Proxy is optional, not required for normal kubectl commands.

## Nugget 2 — Multi-cluster and declarative workloads

### Steps 1–6 — Profiles, independent clusters, workloads and Services (review)

Earlier step boundaries reconstructed from the training discussion. Existing profiles: `minikube` and `lab-dev`. Each is a single-node cluster. Last observed node addresses were 192.168.50.224 and 192.168.50.34 respectively; verify rather than assume. Both can use the same internal Service CIDR independently.

```powershell
# Start existing profiles explicitly when needed
minikube start -p minikube
minikube start -p lab-dev
minikube status -p lab-dev
kubectl --context=lab-dev get nodes
kubectl --context=minikube get nodes
# Historical creation commands; skip if already present
kubectl --context=lab-dev -n default create deployment dev-web --image=nginx
kubectl --context=minikube -n default create deployment prod-web --image=httpd
kubectl --context=minikube -n default expose deployment prod-web --name=prod-web-svc --type=ClusterIP --port=80 --target-port=80
kubectl --context=minikube -n default describe service prod-web-svc
kubectl --context=minikube -n default get endpointslices -l kubernetes.io/service-name=prod-web-svc -o wide
kubectl --context=minikube -n default get pods -l app=prod-web -o wide --show-labels
```

Port-forward test: `kubectl --context=minikube -n default port-forward deployment/prod-web 8080:80`; in another terminal `curl.exe http://localhost:8080`. Stop forwarding with Ctrl+C. ClusterIP is virtual and distinct from Pod and node addresses. Service selectors match Pod labels within the Service namespace.

### Steps 7–8 — Internal DNS and connectivity

```powershell
kubectl --context=minikube -n default run net-debug --image=busybox:1.36 --restart=Never -it --rm -- /bin/sh
```

Inside the temporary Pod:

```sh
cat /etc/resolv.conf
nslookup kubernetes.default.svc.cluster.local
nslookup prod-web-svc.default.svc.cluster.local
nslookup prod-web-svc
wget -qO- http://prod-web-svc
exit
```

Compare with direct Pod IP and Service IP using current values from `get pods -o wide` and `get svc`. DNS search suffixes and ndots affect resolution; BusyBox nslookup may behave differently from application resolvers.

### Steps 9–10 — Scaling and self-healing

```powershell
kubectl --context=minikube -n default scale deployment prod-web --replicas=3
kubectl --context=minikube -n default rollout status deployment/prod-web
kubectl --context=minikube -n default get deployments,replicasets,pods,services
kubectl --context=minikube -n default get pods -l app=prod-web -o wide -w
```

In a second terminal, delete one **verified disposable** prod-web Pod by its actual name: `kubectl --context=minikube -n default delete pod <actual-pod-name>`. Observe replacement; stop watch with Ctrl+C. ReplicaSet maintains count; replacement has new identity, Service remains stable. Capture logs and describe before deleting a genuinely faulty Pod. Container restart is not the same as Pod replacement.

### Step 11 — Logs and troubleshooting

```powershell
kubectl --context=minikube -n default logs -l app=prod-web --prefix=true --tail=-1
kubectl --context=minikube -n default logs -l app=prod-web --prefix=true --since=30m --timestamps=true
kubectl --context=minikube -n default logs -l app=prod-web --all-containers=true --prefix=true
kubectl --context=minikube -n default get events --sort-by=.metadata.creationTimestamp
```

Use `logs <pod> -c <container> --previous` for a previous container instance, `-f` to follow, and `describe pod <pod>` for events/status. Logs are stdout/stderr captured by runtime; durable centralized logging comes later.

### Steps 12–14 — Namespaces and identical resource names

Historical creation commands (skip existing resources):

```powershell
kubectl --context=lab-dev create namespace development
kubectl --context=lab-dev create namespace testing
kubectl --context=lab-dev -n development create deployment web-app --image=nginx
kubectl --context=lab-dev -n testing create deployment web-app --image=httpd
kubectl --context=lab-dev -n development expose deployment web-app --name=web-svc --type=ClusterIP --port=80 --target-port=80
kubectl --context=lab-dev -n testing expose deployment web-app --name=web-svc --type=ClusterIP --port=80 --target-port=80
kubectl --context=lab-dev get deployments -A
kubectl --context=lab-dev get services -A
kubectl --context=lab-dev -n kube-node-lease get leases
```

Namespaces scope names and selectors but do not automatically isolate network traffic. `get all` does not return every resource type. CoreDNS is a cluster add-on, not a core control-plane component. Inspect control-plane static Pods with `kubectl --context=lab-dev -n kube-system get pods`.

### Steps 15–16 — Cross-namespace service discovery

```powershell
kubectl --context=lab-dev -n development run net-debug --image=busybox:1.36 --restart=Never -it --rm -- /bin/sh
```

```sh
cat /etc/resolv.conf
wget -qO- http://web-svc
wget -qO- http://web-svc.testing
wget -qO- http://web-svc.testing.svc.cluster.local
exit
```

Repeat in testing (change `-n development` to `-n testing`); short name now returns Apache, `web-svc.development` returns nginx. Fully qualified name format: `<service>.<namespace>.svc.cluster.local` in this lab. Previously BusyBox nslookup returned NXDOMAIN for dotted partial names even though wget worked.

### Step 17 — Inspect and generate YAML

```powershell
kubectl --context=lab-dev -n development get deployment web-app -o yaml
kubectl --context=lab-dev -n development create deployment web-app --image=nginx --dry-run=client -o yaml
```

Live output contains status and server-managed metadata; generated manifest is simpler. Do not blindly copy live status or generated identifiers into source manifests. Client dry-run generates locally (may still use discovery/schema reads); server dry-run evaluates the mutation through authorization, validation and admission without persisting it. Neither guarantees workload health.

### Step 18 — First declarative Deployment

Repository: `C:\localrepo\CloudForge`. File: `labs/kubernetes/deployments/deployment.yaml`.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: forge-web
  namespace: development
  labels:
    app: forge-web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: forge-web
  template:
    metadata:
      labels:
        app: forge-web
    spec:
      containers:
        - name: nginx
          image: nginx:1.28
          ports:
            - containerPort: 80
```

Windows diff setup (confirmed working; added to PowerShell profile):

```powershell
$env:PATH += ';C:\Program Files\Git\usr\bin'
$env:KUBECTL_EXTERNAL_DIFF = 'diff.exe -u -N'
```

Avoid quoted executable paths in KUBECTL_EXTERNAL_DIFF: kubectl split the path at the space. Adding Git utilities to PATH can affect command resolution; appending rather than prepending reduces collisions.

```powershell
Set-Location C:\localrepo\CloudForge\labs\kubernetes\deployments
kubectl --context=lab-dev apply -f deployment.yaml --dry-run=server
kubectl --context=lab-dev diff -f deployment.yaml
$LASTEXITCODE
kubectl --context=lab-dev -n development get deployments
```

Expected before first apply: diff 1; forge-web absent. Diff exit 0 = no proposed change, 1 = differences, >1 = error. Review output, not just code. Save editor changes before invoking kubectl.

### Step 19 — Apply and verify (confirmed)

```powershell
kubectl --context=lab-dev apply -f deployment.yaml
kubectl --context=lab-dev -n development get deployments,replicasets,pods
kubectl --context=lab-dev diff -f deployment.yaml
$LASTEXITCODE
```

Observed exit 0 after apply. Two forge-web Pods desired; existing web-app remains. Diff 0 does not prove health or absence of unrelated drift.

### Step 20 — Declarative Service (confirmed)

File: `labs/kubernetes/services/service.yaml`.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: forge-web-svc
  namespace: development
  labels:
    app: forge-web
spec:
  type: ClusterIP
  selector:
    app: forge-web
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

```powershell
Set-Location C:\localrepo\CloudForge\labs\kubernetes\services
kubectl --context=lab-dev apply -f service.yaml --dry-run=server
kubectl --context=lab-dev diff -f service.yaml
# Review before proceeding
kubectl --context=lab-dev apply -f service.yaml
kubectl --context=lab-dev diff -f service.yaml
kubectl --context=lab-dev -n development describe service forge-web-svc
kubectl --context=lab-dev -n development get endpointslices -l kubernetes.io/service-name=forge-web-svc -o wide
kubectl --context=lab-dev -n development get pods -l app=forge-web -o wide
```

Expected two ready backends, DNS `forge-web-svc.development.svc.cluster.local`. User confirmed expected results. Initial empty file produced `no objects passed to apply`; saving resolved it.

### Step 21 — Combined application manifest

Create `labs/kubernetes/applications/forge-web.yaml` by combining the exact Deployment and Service YAML above, separated by a line containing `---`. Keep original files as historical examples only. From now on use the combined file as the authoritative lab definition; do not recursively apply the whole labs directory.

```powershell
Set-Location C:\localrepo\CloudForge\labs\kubernetes\applications
kubectl --context=lab-dev apply -f forge-web.yaml --dry-run=server
kubectl --context=lab-dev diff -f forge-web.yaml
$LASTEXITCODE
# Review before proceeding
kubectl --context=lab-dev apply -f forge-web.yaml
```

Expected: diff 0, both resources unchanged if definitions match. Resource identity depends on API group/resource type/namespace/name, not filename. Idempotency prevents unnecessary changes, not unintended valid changes. Prediction confirmed; actual execution not explicitly reported.

### Step 22 — Scaling and drift (CURRENT)

Change `replicas: 2` to `replicas: 4` in the combined file and save. Use the standard workflow below. Predict Deployment and Service output, ReplicaSet count, whether original Pods survive, Service IP, and ready endpoint count.

```powershell
kubectl --context=lab-dev apply -f forge-web.yaml --dry-run=server
kubectl --context=lab-dev diff -f forge-web.yaml
$LASTEXITCODE
# STOP and review before proceeding
kubectl --context=lab-dev apply -f forge-web.yaml
kubectl --context=lab-dev -n development rollout status deployment/forge-web
kubectl --context=lab-dev -n development get deployments,replicasets,pods,services
kubectl --context=lab-dev -n development get endpointslices -l kubernetes.io/service-name=forge-web-svc -o wide
kubectl --context=lab-dev diff -f forge-web.yaml
$LASTEXITCODE
```

Expected: Deployment configured, Service unchanged, same ReplicaSet and existing Pods, same Service IP, four ready backends eventually, final diff 0. Metadata differences may also appear in diff.

**22.2 — Deliberate drift:** With manifest still at four replicas, use `kubectl --context=lab-dev -n development scale deployment forge-web --replicas=1`. Inspect, diff, review, reapply combined manifest and verify four ready replicas. Explain why Kubernetes maintained one replica until reapply: the live desired state changed, and Kubernetes does not watch your local file.

### Step 23 — Rolling update (planned)

Commit or save a known-good manifest. Change the image from `nginx:1.28` to `nginx:1.27` for a disposable version-change demonstration (not a production upgrade recommendation; confirm tag availability). Validate and review diff, then apply. Watch rollout and inspect old/new ReplicaSets.

```powershell
kubectl --context=lab-dev apply -f forge-web.yaml --dry-run=server
kubectl --context=lab-dev diff -f forge-web.yaml
# Review before proceeding
kubectl --context=lab-dev apply -f forge-web.yaml
kubectl --context=lab-dev -n development rollout status deployment/forge-web --timeout=120s
kubectl --context=lab-dev -n development rollout history deployment/forge-web
kubectl --context=lab-dev -n development get rs,pods -l app=forge-web -o wide
```

Predict why changing Pod template creates a new ReplicaSet whereas scaling does not. Test Service access from a temporary BusyBox Pod. A successful rollout is not a guarantee of zero downtime; probes and rollout settings matter.

### Step 24 — Failure and rollback (planned)

In the disposable forge-web manifest only, change image to `nginx:cloudforge-intentionally-invalid-tag`. Validate/diff/apply after review. Observe that API acceptance does not prove image availability. Use a bounded rollout wait, inspect Pods and events; do not wait indefinitely.

```powershell
kubectl --context=lab-dev -n development rollout status deployment/forge-web --timeout=60s
kubectl --context=lab-dev -n development get pods -l app=forge-web
kubectl --context=lab-dev -n development describe deployment forge-web
kubectl --context=lab-dev -n development get events --sort-by=.metadata.creationTimestamp
kubectl --context=lab-dev -n development rollout history deployment/forge-web
```

Preferred recovery: restore known-good image in Git/local manifest, validate, diff, apply and verify rollout and Service. Alternatively practice `kubectl --context=lab-dev -n development rollout undo deployment/forge-web` after inspecting history; then restore the manifest to the same good state so the next apply does not reintroduce failure. Rollback does not restore databases or arbitrary external state.

### Step 25 — Ownership and lifecycle metadata (planned)

Add these illustrative labels and annotations to Deployment and Service metadata, preserving existing labels. Add ownership labels to Pod template only if you intentionally want a new rollout. Do not alter selectors.

```yaml
labels:
  app: forge-web
  cloudforge.io/owner: platform
  cloudforge.io/lifecycle: lab
annotations:
  cloudforge.io/expires-at: "2027-01-31T00:00:00Z"
```

Validate/diff/apply. Query `kubectl --context=lab-dev -n development get deployments,services -l cloudforge.io/lifecycle=lab --show-labels`. Expiry is illustrative, not an active deletion policy. Reaper is not implemented. Design questions: missing owner, invalid expiry, protected resources, inactivity evidence, dry-run reporting, audit, RBAC, approval and deletion blast radius.

### Step 26 — Declarative cleanup (planned)

Only when finished with forge-web, inspect exact objects and review deletion. Do not delete development namespace or existing web-app. A delete dry-run is not a full cascade preview.

```powershell
kubectl --context=lab-dev -n development get deployment forge-web
kubectl --context=lab-dev -n development get service forge-web-svc
kubectl --context=lab-dev delete -f forge-web.yaml --dry-run=server
# Explicitly approve cleanup before running:
kubectl --context=lab-dev delete -f forge-web.yaml
kubectl --context=lab-dev -n development get deployments,replicasets,pods,services
```

Verify forge-web resources disappear and web-app/web-svc remain. Preserve manifests in Git for reproducibility. Reapply only if desired. Deleting a manifest from disk does not delete its live resources.
