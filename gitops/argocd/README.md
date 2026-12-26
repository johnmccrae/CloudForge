# Argo CD in CloudForge

The `lab-dev` cluster uses the non-HA Argo CD v3.6.7 installation in the `argocd` namespace. This directory installs the GitOps control plane. CloudForge application delivery is still manual. An empty Applications view is expected at this stage.

## How delivery works

The [GitHub Actions workflow](../../.github/workflows/build.yml) publishes the API image to GitHub Container Registry (GHCR) on pushes to `main`. It tags the image with both `latest` and a commit-specific tag. The [API Deployment](../../deploy/kubernetes/cloudforge-api.yaml) selects a specific commit tag in Git. Publishing a new image leaves that selection unchanged.

Kubernetes controllers reconcile live resources against the specifications stored in the Kubernetes API. For example, if a Pod disappears, the ReplicaSet controller replaces it to maintain the requested replica count.

Argo CD adds a second reconciliation loop. Once an `Application` connects a Git path and revision to a cluster and namespace, Argo CD compares rendered manifests with live resources. A sync applies differences through the Kubernetes API. For example, a committed image change would reach the Deployment on sync, then Kubernetes would roll out Pods using the new image from GHCR. Detecting drift and automatically correcting it are separate capabilities.

| Component | Responsibility |
| --- | --- |
| API server (`argocd-server`) | Serves the UI and API, authenticates users and enforces permissions. |
| Repository server | Fetches source revisions and renders desired Kubernetes manifests. |
| Application controller | Compares desired and live state, assesses health and executes syncs. |
| ApplicationSet controller | Generates Applications from templates and inputs such as Git directories. |
| Dex | Brokers sign-in with external identity providers when configured. |
| Redis | Caches data to reduce repeated computation and API requests. |
| Notifications controller | Sends configured alerts for events such as failed syncs. |

## Installation and maintenance

[kustomization.yaml](kustomization.yaml) combines the local [Namespace](namespace.yaml) with the upstream [v3.6.7 installation](https://github.com/argoproj/argo-cd/blob/v3.6.7/manifests/install.yaml). Kustomize assigns namespaced resources to `argocd`. Cluster-wide resources such as custom resource definitions (CRDs) retain cluster scope.

The release tag keeps repeated renders on the same upstream version. The `stable` branch can change between runs without a local commit. For upgrades, review upstream migration guidance, change the tag in Git and inspect the rendered changes. The standard non-HA installation saves lab resources at the cost of possible downtime while a failed component restarts.

Run these PowerShell examples from the [repository root](../../README.md) with `kubectl`, access to the upstream manifest and permissions for both namespaced and cluster-wide resources. **Specify `--context=lab-dev` on every cluster operation.**

Render locally to inspect the combined YAML without contacting the cluster.

```powershell
kubectl kustomize .\gitops\argocd
```

### Fresh cluster considerations

Installation on a completely fresh cluster has **not been verified**. The bundle includes the Namespace, but it must exist before the API can accept namespaced resources. A server dry run does not persist the Namespace for subsequent requests. If the namespace check returns `NotFound`, create it separately before validating the bundle.

```powershell
kubectl --context=lab-dev get namespace argocd
```

Only if missing, run the following command. It changes the cluster.

```powershell
kubectl --context=lab-dev apply --server-side -f .\gitops\argocd\namespace.yaml
```

### Preview and apply

Server-side apply lets the API server merge declared fields and track which manager owns each field. Investigate ownership conflicts before overriding another manager's changes.

These previews are optional. A server dry run checks API validation and admission without saving the proposed resources. It is useful after configuration changes. A diff shows what would change on the live cluster, especially during upgrades or when investigating drift.

```powershell
kubectl --context=lab-dev apply --server-side --dry-run=server -k .\gitops\argocd
kubectl --context=lab-dev diff --server-side -k .\gitops\argocd
```

For `diff`, `$LASTEXITCODE` is 0 for no differences, 1 for differences and greater than 1 for errors. Keep output private because it may include Secret data.

To install or update Argo CD, apply the bundle. This writes resources to the cluster. Check readiness below before signing in.

```powershell
kubectl --context=lab-dev apply --server-side -k .\gitops\argocd
```

## Operational checks

```powershell
kubectl --context=lab-dev -n argocd get pods
kubectl --context=lab-dev -n argocd get deployments,statefulsets
kubectl --context=lab-dev -n argocd get services
kubectl --context=lab-dev -n argocd get deployment argocd-server -o jsonpath='{.spec.template.spec.containers[0].image}'
```

After startup, expect running Pods with all containers ready and stable restart counts. Deployment availability and StatefulSet readiness should match desired replicas. The application controller runs as a StatefulSet. Look for `argocd-server` exposing TCP port 443. The server image should end in `:v3.6.7`. This checks the configured version. To verify the binary in a running server Pod, run the following command and look for version `v3.6.7` (possibly followed by build metadata).

```powershell
kubectl --context=lab-dev -n argocd exec deployment/argocd-server -- argocd-server --version
```

Check the existing [CloudForge ingress](../../deploy/kubernetes/ingress.yaml) independently before and after maintenance from a machine that resolves the lab hostname.

```powershell
$response = Invoke-WebRequest -UseBasicParsing -Uri 'http://cloudforge.lab.test/health'
$response.StatusCode
($response.Content | ConvertFrom-Json).status
```

Expect HTTP `200` and `healthy` from the [API health endpoint](../../src/CloudForge.Api/Program.cs). This checks the application path independently of Argo CD readiness.

## Management interface and first sign-in

Keep this command running in a separate PowerShell window.

```powershell
kubectl --context=lab-dev -n argocd port-forward svc/argocd-server 8080:443
```

Open [https://localhost:8080](https://localhost:8080). The default self-signed certificate can trigger a browser trust warning. Verify the context and local tunnel before proceeding. Stop forwarding with Ctrl+C when finished. This temporary tunnel is for local development. Production access would require a separate design with trusted TLS and access controls.

1. For first sign-in, use the built-in `admin` account. In a private PowerShell session without transcription or screen sharing, decode the bootstrap password. The last line displays it in plain text.

   ```powershell
   $encoded = kubectl --context=lab-dev -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}'
   if ($LASTEXITCODE -ne 0 -or -not $encoded) { throw 'Initial password unavailable.' }
   [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($encoded))
   ```

2. Sign in and select **User Info → Update Password**. Enter the current password, set a unique replacement and store it in a password manager.
3. Sign out and confirm that the replacement works in a new session. Only after successful rotation, remove the bootstrap Secret.

   ```powershell
   kubectl --context=lab-dev -n argocd delete secret argocd-initial-admin-secret
   ```

**Preserve `argocd-secret`.** This primary Secret contains the active password hash and server signing key. Deleting it can disrupt authentication and invalidate sessions. Base64 is reversible. Never commit credentials, encoded Secret values or terminal captures to Git because copies can persist in history and clones.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Unexpected cluster or connection failure | List local contexts with `kubectl config get-contexts`. Check the `lab-dev` entry and use `--context=lab-dev` explicitly. |
| Namespace missing | Confirm the context first, then follow the fresh cluster instructions above. |
| Pod pending, restarting or unable to pull an image | Use the commands below. Check events for scheduling and image errors, then logs for startup failures. |
| Local port already in use | Stop the previous tunnel or replace `8080:443` with `8081:443` and browse to `https://localhost:8081`. |
| Initial login fails | Check server readiness and the `admin` username. Use the decoded value. After rotation the bootstrap Secret may be absent or stale. Use the saved replacement or contact the lab administrator for recovery. |

Replace the example Pod name with one from `get pods`.

```powershell
$pod = 'replace-with-pod-name'
kubectl --context=lab-dev -n argocd describe pod $pod
kubectl --context=lab-dev -n argocd logs $pod --all-containers --tail=100
```

## Future work

CloudForge has yet to configure the following capabilities.

- Repository integration and declarative Argo CD `Application` resources
- Automated synchronization and self-healing
- Automated container image version updates in Git
- `AppProject` governance for allowed sources, destinations and resources
- Permanent Argo CD ingress with trusted TLS certificates
- Enterprise identity integration
- High availability and disaster recovery

See the upstream [getting started guide](https://argo-cd.readthedocs.io/en/stable/getting_started/) and [architecture overview](https://argo-cd.readthedocs.io/en/stable/operator-manual/architecture/) for background.
