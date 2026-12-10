variable "name" {
  description = "Project name, used as a prefix everywhere."
  type        = string
  default     = "fintech"
}

variable "environment" {
  description = "dev or prod."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "region" {
  description = "AWS region. Frankfurt keeps customer data in the EU."
  type        = string
  default     = "eu-central-1"
}

# ------------------------------------------------------------------- network ---

variable "vpc_cidr" {
  description = "CIDR of the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Availability zones to use."
  type        = number
  default     = 3
}

variable "single_nat_gateway" {
  description = "Share one NAT gateway across AZs (cheaper, not zone-resilient)."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Retention of EKS control plane and VPC flow logs."
  type        = number
  default     = 365
}

# ------------------------------------------------------------------- cluster ---

variable "kubernetes_version" {
  description = "EKS Kubernetes version."
  type        = string
  default     = "1.33"
}

variable "endpoint_public_access" {
  description = "Expose the API endpoint publicly (restricted to public_access_cidrs)."
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint."
  type        = list(string)
  default     = []
}

variable "admin_principal_arns" {
  description = "IAM roles that get cluster-admin (e.g. an SSO admin role, the CI deploy role)."
  type        = list(string)
  default     = []
}

variable "node_instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
  default     = ["m6i.large"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  description = "Minimum nodes."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum nodes."
  type        = number
  default     = 6
}

variable "node_desired_size" {
  description = "Initial nodes."
  type        = number
  default     = 3
}

# ------------------------------------------------------------------ database ---

variable "db_engine_version" {
  description = "PostgreSQL version."
  type        = string
  default     = "17"
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.medium"
}

variable "db_allocated_storage" {
  description = "Initial storage in GiB."
  type        = number
  default     = 20
}

variable "db_multi_az" {
  description = "Run a synchronous standby in a second AZ."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Point-in-time recovery window in days."
  type        = number
  default     = 7
}

variable "db_deletion_protection" {
  description = "Protect the database from deletion (and keep a final snapshot)."
  type        = bool
  default     = true
}

# ---------------------------------------------------------------- workloads ---

variable "services" {
  description = "Microservices that get their own runtime secret."
  type        = list(string)
  default     = ["payments", "onboarding", "ledger", "search"]
}

variable "secret_version" {
  description = "Increase by one to generate and write new service passwords."
  type        = number
  default     = 1
}

# -------------------------------------------------------------------- GitOps ---

variable "repo_url" {
  description = "Git repository Argo CD syncs from."
  type        = string
}

variable "target_revision" {
  description = "Branch or tag Argo CD syncs."
  type        = string
  default     = "main"
}

variable "domain" {
  description = "Base domain; services are published under api.<domain>."
  type        = string
}

variable "acme_email" {
  description = "Contact e-mail for Let's Encrypt."
  type        = string
}
