# fintech-k8s-platform

[![terraform](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/terraform.yml/badge.svg)](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/terraform.yml)
[![kubernetes](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/kubernetes.yml/badge.svg)](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/kubernetes.yml)
[![image](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/image.yml/badge.svg)](https://github.com/yaryond/fintech-k8s-platform/actions/workflows/image.yml)
[![License: MIT](https://img.shields.io/github/license/yaryond/fintech-k8s-platform)](LICENSE)

A security-first Kubernetes platform for a fintech microservice system, built with **Terraform** and **GitOps (Argo CD)**.
The same GitOps layer runs on **AWS EKS** (dev / prod) and on a **local kind cluster**, so everything except the AWS
infrastructure can be tried on a laptop without a cloud account.

The platform runs a typical fintech microservice layout with four
microservices — **Payments**, **Onboarding**, **Ledger** and **Search**. Payments runs its own demo service
([`services/payments-api`](services/payments-api)), built, scanned and signed in CI; the other three use
[podinfo](https://github.com/stefanprodan/podinfo) as a stand-in, so the repository stays self-contained.

> Status: portfolio project. Runs end to end on a local kind cluster (13/13 Argo CD apps Synced / Healthy).
> The AWS stack is checked in CI (validate, tflint, checkov, Trivy, `terraform test`) but has not been applied to a live account.
> Issues found and fixed along the way: [docs/troubleshooting.md](docs/troubleshooting.md).

---

## Architecture

```mermaid
flowchart TB
  subgraph tf["Terraform"]
    direction LR
    boot["bootstrap<br/>S3 state + KMS<br/>(native S3 locking)"]
    aws["environments/aws<br/>dev · prod"]
    local["environments/local<br/>kind"]
  end

  subgraph awsinfra["AWS eu-central-1"]
    direction TB
    vpc["VPC · 3 AZ<br/>public / private / isolated DB subnets<br/>flow logs (KMS)"]
    eks["EKS 1.33<br/>access entries · KMS secrets encryption<br/>Pod Identity · IMDSv2 hop=1<br/>VPC CNI network policies"]
    rds["RDS PostgreSQL 17<br/>KMS · force TLS · PITR<br/>RDS-managed master secret"]
    sm["Secrets Manager<br/>one secret per service<br/>(write-only, never in state)"]
  end

  subgraph git["Git (this repo)"]
    root["gitops/root<br/>app of apps"]
  end

  subgraph k8s["Cluster (reconciled by Argo CD)"]
    direction TB
    base["wave -5 · cluster-base<br/>namespace (PSA restricted), quota,<br/>default-deny NetworkPolicy, gp3"]
    addons["wave -3/-2 · kube-prometheus-stack · Kyverno<br/>cert-manager · External Secrets · Traefik"]
    cfg["wave 0 · cluster-config + policies<br/>Gateway · ClusterIssuer · ClusterSecretStore<br/>Kyverno ClusterPolicies"]
    svc["wave 10 · services (fintech namespace)<br/>payments · onboarding · ledger · search"]
    base --> addons --> cfg --> svc
  end

  aws --> vpc & eks & rds & sm
  aws -- "Argo CD + root app<br/>+ cluster facts" --> root
  local -- "Argo CD + root app" --> root
  root --> k8s
  sm -. "External Secrets<br/>(Pod Identity)" .-> svc
  svc -. "5432, TLS" .-> rds
```

**Request path:** client → NLB → Traefik (Gateway API, TLS by cert-manager) → `HTTPRoute` → payments / onboarding.
Ledger and search are internal only.

| Service    | Exposed                    | May call | Egress                  | Data class   |
|------------|----------------------------|----------|-------------------------|--------------|
| payments   | `/payments`                | ledger   | PostgreSQL              | confidential |
| onboarding | `/onboarding`              | –        | PostgreSQL, HTTPS (IDV) | restricted   |
| ledger     | no (payments, search only) | –        | PostgreSQL              | confidential |
| search     | no                         | ledger   | PostgreSQL              | internal     |

Every arrow in this table is a NetworkPolicy; everything else is denied.

---

## Repository layout

```
terraform/
  bootstrap/                 S3 state bucket (KMS, versioning, TLS-only), one-time
  modules/
    kms/                     key per purpose, rotation on (+ tests/, mocked provider)
    vpc/                     3-AZ VPC, NAT per AZ or shared, S3 endpoint, flow logs (+ tests/)
    eks/                     cluster, access entries, managed add-ons, node group
    rds/                     PostgreSQL, hardened parameter group, enhanced monitoring
    pod-identity/            IAM role ↔ Kubernetes service account
    argocd-bootstrap/        Argo CD + root Application (the Terraform → GitOps handoff)
  environments/
    aws/                     one root module, env/dev.tfvars + env/prod.tfvars
    local/                   kind cluster + the same GitOps bootstrap
gitops/
  root/                      app of apps: AppProjects + one Application per component
  platform/cluster-base/     namespace, PSA, quota, default-deny, storage class
  platform/cluster-config/   Gateway, ClusterIssuer, ClusterSecretStore
  policies/                  Kyverno ClusterPolicies
  services/<name>/           per-service values (+ values-prod.yaml)
charts/fintech-service/      one hardened chart for all services
services/payments-api/       demo payments service (FastAPI): probes, metrics, tests, Dockerfile
.github/workflows/           terraform.yml, kubernetes.yml, image.yml
```

---

## Design decisions

**Terraform stops at Argo CD.** Terraform owns cloud resources and installs only Argo CD plus one root Application.
All in-cluster components come from Git. Facts that only Terraform knows (region, database subnet CIDRs, secret
prefix) are passed to the charts as `global` values of the root app, so there is no copy-paste between the two layers.

**One root module, many environments.** `environments/aws` is a single composition; dev and prod differ only in
`env/*.tfvars` and `env/*.s3.tfbackend`. That keeps prod from drifting away from what was tested in dev.

**No secrets in Terraform state.**
- RDS master password: `manage_master_user_password` (RDS creates and rotates it in Secrets Manager).
- Service credentials: generated by an `ephemeral "random_password"` and written with the write-only
  `secret_string_wo` attribute (Terraform ≥ 1.11). The value never appears in a plan or in state.
- In the cluster, External Secrets Operator reads them with **EKS Pod Identity** (no static keys, no IRSA/OIDC
  plumbing). Its IAM role can read only `fintech/<env>/*`.

**Defense in depth for workloads.**
1. Pod Security Admission `restricted` on the namespace (no root, no privilege escalation, seccomp).
2. Kyverno: resources + probes required, data-classification label, no `default` service account, read-only root
   filesystem, approved registries only, no `:latest`. Own images (`ghcr.io/yaryond/*`) must carry a keyless cosign
   signature from this repository's image workflow, verified at admission and pinned to the signed digest.
3. Default-deny NetworkPolicy; each service opens exactly its own paths (enforced by the VPC CNI policy agent on EKS,
   by kindnet locally).
4. Argo CD `AppProject` for service teams: only the `fintech` namespace, no cluster-scoped resources, no quota changes.

**Signed images, deployed by digest.** The image workflow runs unit tests, builds the image, and stops if Trivy finds a
fixable HIGH or CRITICAL vulnerability. Only then is the image pushed to GHCR by digest, described by an SPDX SBOM
(syft), and signed keyless with cosign through GitHub OIDC (the SBOM is attached as a signed attestation). The
workflow then writes the new tag and digest into `gitops/services/payments/values.yaml`; Argo CD deploys it, and
Kyverno admits the pod only if the signature was made by this repository's workflow on `main`.

**Cluster access.** EKS access entries with `authentication_mode = API`; the cluster creator gets no implicit admin.
IMDSv2 with hop limit 1 keeps pods away from node credentials. Nodes are reached through SSM, not SSH.
Kubernetes Secrets are envelope-encrypted with a customer-managed KMS key; all five control-plane log types,
including audit, go to a KMS-encrypted log group.

**Data.** PostgreSQL lives in subnets without any internet route, accepts only TLS, logs connections, and keeps
35 days of point-in-time recovery in prod (Multi-AZ, deletion protection, final snapshot).

**Gateway API instead of Ingress.** ingress-nginx is retired upstream, so the platform uses Traefik as a Gateway API
implementation. cert-manager issues certificates for the Gateway listener.

**Region.** `eu-central-1` (Frankfurt) keeps customer data in the EU.

**Dev vs. prod**

|                      | dev                         | prod                          |
|----------------------|-----------------------------|-------------------------------|
| NAT                  | one shared                  | one per AZ                    |
| Nodes                | Spot, 2–4                   | On-demand, 3–9                |
| API endpoint         | public, CIDR-restricted     | private only                  |
| RDS                  | single-AZ, 7 days PITR      | Multi-AZ, 35 days PITR        |
| Logs                 | 90 days                     | 400 days                      |
| Platform replicas    | 1                           | HA (Kyverno 3, Traefik 3, …)  |

---

## Run it locally (kind)

Requirements: Docker, Terraform ≥ 1.11, kubectl. Argo CD pulls from GitHub, so fork the repo and point
`repo_url` at your fork if you want to change things.

```bash
make local-up          # kind cluster + Argo CD + root app (~5 min until all apps are green)
make local-ui          # Argo CD https://localhost:8080, Grafana http://localhost:3000, gateway :8000

curl -H "Host: api.fintech.localtest.me" http://localhost:8000/payments/healthz
curl -H "Host: api.fintech.localtest.me" -H "Content-Type: application/json" \
     -d '{"amount":"25.00","currency":"EUR","reference":"INV-1"}' http://localhost:8000/payments/payments
curl -H "Host: api.fintech.localtest.me" http://localhost:8000/onboarding/

make local-down
```

Try the guardrails:

```bash
# Blocked by Kyverno (no resources, no probes, :latest)
kubectl -n fintech run test --image=ghcr.io/stefanprodan/podinfo:latest

# Ledger is not reachable from onboarding (no NetworkPolicy path) – times out
kubectl -n fintech exec deploy/onboarding -- wget -qO- -T 3 http://ledger/healthz
```

## Deploy to AWS

```bash
# 1. State bucket (once per account)
terraform -chdir=terraform/bootstrap init && terraform -chdir=terraform/bootstrap apply
#    put the bucket name into terraform/environments/aws/env/*.s3.tfbackend

# 2. Adjust env/dev.tfvars: repo_url, domain, acme_email, public_access_cidrs

# 3. Plan and apply
make aws-plan ENV=dev
make aws-apply ENV=dev

$(terraform -chdir=terraform/environments/aws output -raw configure_kubectl)
```

Prod has a private API endpoint, so its apply has to run from inside the VPC (self-hosted runner, or a VPN).
Before `terraform destroy`, delete the root Application and wait until Traefik's load balancer is gone, otherwise the
VPC cannot be deleted.

---

## Screenshots

Captured from a local end-to-end run on kind (see [docs/images/](docs/images/README.md)).

**Argo CD: all 13 applications `Synced` / `Healthy`**

![Argo CD: all applications Synced / Healthy](docs/images/argocd-applications.png)

**Argo CD: payments resource tree**

![Argo CD: payments resource tree](docs/images/argocd-payments-tree.png)

**Grafana: payments request rate by path and status, while sending test payments through the gateway**

![Grafana: payments request rate](docs/images/grafana-payments.png)

**Kyverno: an image under `ghcr.io/yaryond` that cannot be verified is rejected at admission**

![Kyverno rejecting an unverifiable image](docs/images/kyverno-denied.png)

**GitHub Actions: image pipeline with tag and digest**

![GitHub Actions: image pipeline](docs/images/ci-image-pipeline.png)

---

## CI

| Workflow          | Checks                                                                                  |
|-------------------|-----------------------------------------------------------------------------------------|
| `terraform.yml`   | `fmt`, `validate`, tflint (AWS ruleset), checkov → code scanning, `terraform test` for modules (mocked AWS provider), `plan` on PRs via GitHub OIDC (no AWS keys in GitHub) |
| `kubernetes.yml`  | `helm lint` and render for local/dev/prod, kubeconform with CRD schemas, Kyverno policies against the rendered services (including signature verification), Trivy config scan |
| `image.yml`       | unit tests, build, Trivy image gate, push by digest, SBOM (syft), cosign keyless signature + SBOM attestation, GitOps bump of the deployed digest |

Accepted checkov findings are skipped inline with a reason next to the resource (`#checkov:skip=...`), so every
exception is reviewable in the code. Renovate keeps Terraform providers, Helm charts and (digest-pinned) GitHub
Actions up to date.

---

## Roadmap

- Database roles per service (Atlas / Flyway job) and IAM database authentication instead of passwords
- Karpenter instead of a fixed managed node group
- Argo CD SSO (OIDC) and RBAC per team; Argo CD Image Updater
- Velero backups and a restore drill; Grafana dashboards + SLO alerts per service
- Move the Kyverno policies to the CEL-based `ValidatingPolicy` / `ImageValidatingPolicy` (the `kyverno.io/v1` ClusterPolicy kind is deprecated)

## License

MIT
