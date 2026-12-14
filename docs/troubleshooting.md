# Troubleshooting log

Issues found while bringing the platform up for the first time (December 2026), from CI logs and cluster state.
Each one was fixed in Git; none needed a manual change in the cluster.

| # | Symptom | Root cause | Fix |
|---|---------|------------|-----|
| 1 | CI: `Unable to resolve action trivy-action@0.33.1` | After a supply-chain incident, trivy-action re-published its tags with a `v` prefix | `aquasecurity/trivy-action@v0.36.0`; Renovate pins actions to digests |
| 2 | CI: `cluster-config/Chart.yaml: no such file` | The `.gitignore` pattern `*-config` (meant for the kind kubeconfig) also ignored the `cluster-config` chart | Narrowed it to `terraform/environments/local/*-config` |
| 3 | Trivy job always red, no findings in the log | With SARIF output the action ignores the severity filter, so LOW findings failed the job | Split into a HIGH/CRITICAL gate (table output) and a non-blocking SARIF report |
| 4 | A push did not trigger CI | Push path filters did not include `.github/**` | Added it, plus `workflow_dispatch` for manual runs |
| 5 | `etcdserver: request timed out` | First start on a laptop: image pulls pushed one kind node to 160% CPU | Transient; confirmed with `docker stats` that memory was sufficient |
| 6 | Root app stopped before wave -2 | A wave was briefly Degraded while starting; the root app had no retry policy | Added `retry` with exponential backoff to the root Application |
| 7 | Ledger rejected: `rollingUpdate: Forbidden ... Recreate` | Helm deep-merges values: overriding `strategy.type` kept the default `rollingUpdate` block | Chart renders `rollingUpdate` only for the `RollingUpdate` strategy |
| 8 | `cannot reference a different revision of the same repository` | Multi-source Application: chart and `$values` resolved to different commits after a push mid-sync | Single source; value files referenced by relative path |
| 9 | Apps Healthy but OutOfSync | Controllers and webhooks (External Secrets, Gateway API, Kyverno) add default fields | Argo CD server-side diff; Kyverno rule defaults declared explicitly in Git |
| 10 | Trivy CRITICAL AWS-0040/0041: public EKS endpoint | The variable defaulted to a public endpoint | Private endpoint by default; dev opts in with a single allowed CIDR |
| 11 | Image workflow: Trivy found 9 HIGH CVEs (glibc, OpenSSL, zstd) | `python:3.13-slim` had not yet been rebuilt with the latest Debian security fixes | `apt-get upgrade` in the runtime stage; the image was published only after the scan passed |
| 12 | CI Kyverno step green, but `pass: 0, fail: 0, skip: 816` | `helm template` output had no `metadata.namespace`, and every policy matches only the `fintech` namespace, so all rules were skipped since the first run | Chart sets `namespace: {{ .Release.Namespace }}` on every resource; CI now fails when no rule applied |
| 13 | CI signature check failed: `error updating to TUF remote mirror: invalid key` | The Kyverno CLI action installs v1.10 by default, which ships an outdated Sigstore TUF root, so it cannot verify any keyless signature | Pinned the CLI to v1.19.2 and the in-cluster Kyverno chart to 3.9.2 (same version) |
| 14 | `make local-down` stuck at `Unable to uninstall Helm release argocd`; the next `make local-up` failed with `argocd has no deployed releases` | `terraform destroy` uninstalled every Helm release before deleting the cluster; one uninstall hung and left the release half-removed in the state | `local-down` drops the GitOps module from the state and destroys only the kind cluster, which removes the releases with it |

## Verified behaviour

- Kyverno rejects a non-compliant Deployment (`:latest`, no limits, no probes, default service account) at admission; Pod Security Admission `restricted` warns on the same object.
- NetworkPolicies: `payments -> ledger` returns `{"status":"OK"}`; `onboarding -> ledger` times out (default deny, enforced on both sides).
- payments runs its own image, pinned by digest (`ghcr.io/yaryond/payments-api:sha-eb1b330@sha256:9ef7e7f1…`); the other services run podinfo, which the signature policy does not cover.
- An image under `ghcr.io/yaryond` that Kyverno cannot verify is denied by `fintech-image-signatures` (tested with a tag that does not exist).
- `POST /payments/payments` through the Traefik gateway returns `201` with `"status":"accepted"`; Prometheus scrapes all seven `fintech` pods and shows the request rate.
- External Secrets syncs all four service secrets; 13/13 Argo CD applications `Synced / Healthy` on kind.
