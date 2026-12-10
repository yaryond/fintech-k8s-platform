# Terraform installs exactly two things into the cluster: Argo CD and one
# root Application. Everything else in the cluster is reconciled from Git.
# Cluster facts that only Terraform knows (region, DB subnets, ...) are handed
# over to Git-managed charts through the root app's "global" values.

resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = "argocd"
  create_namespace = true
  wait             = true
  timeout          = 600

  values = [yamlencode({
    global = {
      domain = var.argocd_domain
    }
    configs = {
      params = {
        # Compare against what the API server stores, so defaults added by
        # controllers and webhooks are not reported as drift.
        "controller.diff.server.side" = "true"
      }
      cm = {
        "exec.enabled"           = false
        "timeout.reconciliation" = "120s"
        # Child Applications report health to the root app, so sync waves wait for them.
        "resource.customizations.health.argoproj.io_Application" = <<-EOT
          hs = {}
          hs.status = "Progressing"
          hs.message = ""
          if obj.status ~= nil and obj.status.health ~= nil then
            hs.status = obj.status.health.status
            if obj.status.health.message ~= nil then
              hs.message = obj.status.health.message
            end
          end
          return hs
        EOT
      }
    }
    dex = {
      enabled = false
    }
    controller = {
      metrics = { enabled = true }
    }
    server = {
      metrics = { enabled = true }
    }
    repoServer = {
      metrics = { enabled = true }
    }
  })]
}

resource "helm_release" "root" {
  name       = "root-app"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version
  namespace  = "argocd"

  values = [yamlencode({
    applications = {
      root = {
        namespace = "argocd"
        project   = "default"
        source = {
          repoURL        = var.repo_url
          targetRevision = var.target_revision
          path           = "gitops/root"
          helm = {
            valueFiles = ["values-${var.environment}.yaml"]
            valuesObject = {
              repoURL        = var.repo_url
              targetRevision = var.target_revision
              global         = merge({ environment = var.environment }, var.global_values)
            }
          }
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "argocd"
        }
        syncPolicy = {
          retry = {
            limit = 10
            backoff = {
              duration    = "10s"
              factor      = 2
              maxDuration = "5m"
            }
          }
          automated = {
            prune    = true
            selfHeal = true
          }
        }
      }
    }
  })]

  depends_on = [helm_release.argocd]
}
