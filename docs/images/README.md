# Screenshots

Images referenced from the main README. Capture them from a local run (`make local-up`, then `make local-ui`),
save them here as PNG with exactly these names, and uncomment the matching line in the README.

| File | What it shows | How to get there |
|------|---------------|------------------|
| `argocd-applications.png` | All Argo CD applications `Synced` / `Healthy` | https://localhost:8080 → Applications (tile view) |
| `argocd-payments-tree.png` | Resource tree of the payments app (Deployment, ExternalSecret, HTTPRoute, NetworkPolicy, ServiceMonitor) | Argo CD → payments |
| `grafana-payments.png` | Request rate and latency of payments-api | http://localhost:3000 → Explore → `rate(http_requests_total{namespace="fintech"}[5m])` |
| `kyverno-denied.png` | A non-compliant Deployment rejected at admission | Terminal output of the guardrail commands in the README |
| `ci-image-pipeline.png` | A green image workflow run with the tag and digest in its summary | GitHub → Actions → image |

Crop to the relevant part, and make sure no personal data (account names, emails, local paths) is visible.
