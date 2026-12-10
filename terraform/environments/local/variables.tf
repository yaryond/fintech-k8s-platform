variable "cluster_name" {
  description = "Name of the kind cluster."
  type        = string
  default     = "fintech-local"
}

variable "kubernetes_version" {
  description = "kindest/node image tag."
  type        = string
  default     = "v1.33.1"
}

variable "repo_url" {
  description = "Git repository Argo CD syncs from (your fork)."
  type        = string
  default     = "https://github.com/yaryond/fintech-k8s-platform.git"
}

variable "target_revision" {
  description = "Branch to sync. Point it at your feature branch to test changes."
  type        = string
  default     = "main"
}
