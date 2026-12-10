output "kubeconfig_path" {
  description = "Kubeconfig written by kind."
  value       = kind_cluster.this.kubeconfig_path
}

output "argocd_admin_password_command" {
  description = "Prints the initial Argo CD admin password."
  value       = module.gitops.admin_password_command
}

output "next_steps" {
  description = "How to reach the UIs."
  value       = <<-EOT
    export KUBECONFIG=${kind_cluster.this.kubeconfig_path}
    kubectl -n argocd port-forward svc/argocd-server 8080:443   # https://localhost:8080
    kubectl -n traefik port-forward svc/traefik 8000:80                  # http://api.fintech.localtest.me:8000/payments
    kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80
  EOT
}
