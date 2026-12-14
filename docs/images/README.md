# Screenshots

Images referenced from the main README, captured from a local run (`make local-up`, then `make local-ui`).
To refresh one, save the new PNG here under the same name.

| File | What it shows | How to get there |
|------|---------------|------------------|
| `argocd-applications.png` | All Argo CD applications `Synced` / `Healthy` | https://localhost:8080 → Applications (tile view) |
| `argocd-payments-tree.png` | Resource tree of the payments app (Deployment, ExternalSecret, HTTPRoute, NetworkPolicy, ServiceMonitor) | Argo CD → payments |
| `grafana-payments.png` | Request rate of payments-api by path and status | http://localhost:3000 → Explore → `sum by (path, status) (rate(http_requests_total{namespace="fintech", job="payments"}[1m]))` |
| `kyverno-denied.png` | An image under `ghcr.io/yaryond` that cannot be verified, rejected at admission | `kubectl -n fintech run unsigned --image=ghcr.io/yaryond/payments-api:not-signed` |
| `ci-image-pipeline.png` | A green image workflow run with the tag and digest in its summary | GitHub → Actions → image |

Crop to the relevant part, and make sure no personal data (account names, emails, local paths) is visible.
