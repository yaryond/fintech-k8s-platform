variable "name" {
  description = "Name prefix for all VPC resources."
  type        = string
}

variable "cidr" {
  description = "VPC CIDR block. A /16 is expected by the subnet layout."
  type        = string

  validation {
    condition     = can(cidrhost(var.cidr, 0)) && tonumber(split("/", var.cidr)[1]) <= 16
    error_message = "cidr must be a valid IPv4 CIDR of size /16 or larger."
  }
}

variable "az_count" {
  description = "Number of availability zones to spread subnets across."
  type        = number
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3."
  }
}

variable "single_nat_gateway" {
  description = "One shared NAT gateway (cheap, for dev) instead of one per AZ (resilient, for prod)."
  type        = bool
  default     = true
}

variable "flow_log_kms_key_arn" {
  description = "KMS key used to encrypt the flow log group."
  type        = string
}

variable "flow_log_retention_days" {
  description = "Retention of VPC flow logs."
  type        = number
  default     = 365
}

variable "tags" {
  description = "Tags for all resources."
  type        = map(string)
  default     = {}
}
