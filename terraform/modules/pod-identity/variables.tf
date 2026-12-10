variable "name" {
  description = "Name prefix of the IAM role."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster the association belongs to."
  type        = string
}

variable "namespace" {
  description = "Namespace of the service account."
  type        = string
}

variable "service_account" {
  description = "Name of the service account."
  type        = string
}

variable "policy_json" {
  description = "Inline IAM policy (JSON) with the permissions the workload needs."
  type        = string
}

variable "tags" {
  description = "Tags for all resources."
  type        = map(string)
  default     = {}
}
