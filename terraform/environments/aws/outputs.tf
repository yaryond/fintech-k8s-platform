output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_name
}

output "configure_kubectl" {
  description = "Command that adds the cluster to your kubeconfig."
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}

output "rds_address" {
  description = "Hostname of the PostgreSQL instance."
  value       = module.rds.address
}

output "rds_master_secret_arn" {
  description = "Secrets Manager ARN of the RDS-managed master credentials."
  value       = module.rds.master_user_secret_arn
}

output "service_secret_arns" {
  description = "Runtime secret of each service."
  value       = { for k, s in aws_secretsmanager_secret.service : k => s.arn }
}

output "argocd_admin_password_command" {
  description = "Prints the initial Argo CD admin password."
  value       = module.gitops.admin_password_command
}
