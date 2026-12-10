# Same GitOps bootstrap as AWS, on a local kind cluster. No cloud account needed.
# kindnet (kind's default CNI) enforces NetworkPolicies, so the network rules
# can be tested locally.

resource "kind_cluster" "this" {
  name           = var.cluster_name
  node_image     = "kindest/node:${var.kubernetes_version}"
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"
    }

    node {
      role = "worker"
    }

    node {
      role = "worker"
    }
  }
}

module "gitops" {
  source = "../../modules/argocd-bootstrap"

  environment     = "local"
  repo_url        = var.repo_url
  target_revision = var.target_revision

  global_values = {
    cloud        = "local"
    clusterName  = kind_cluster.this.name
    domain       = "fintech.localtest.me"
    tlsEnabled   = false
    secretPrefix = "fintech/local"
    database = {
      cidrs = []
    }
  }
}
