variable "environment" {
  description = "Environment name; selects gitops/root/values-<environment>.yaml."
  type        = string

  validation {
    condition     = contains(["local", "dev", "prod"], var.environment)
    error_message = "environment must be local, dev or prod."
  }
}

variable "repo_url" {
  description = "Git repository Argo CD syncs from."
  type        = string
}

variable "target_revision" {
  description = "Branch, tag or commit to sync."
  type        = string
  default     = "main"
}

variable "global_values" {
  description = "Cluster facts passed to every Git-managed chart as .Values.global."
  type        = any
  default     = {}
}

variable "argocd_domain" {
  description = "Hostname of the Argo CD UI."
  type        = string
  default     = "argocd.local"
}

variable "argocd_chart_version" {
  description = "Version of the argo-cd Helm chart."
  type        = string
  default     = "8.0.0"
}

variable "argocd_apps_chart_version" {
  description = "Version of the argocd-apps Helm chart."
  type        = string
  default     = "2.0.2"
}
