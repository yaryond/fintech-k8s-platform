variable "name" {
  description = "Project name; the bucket is <name>-tfstate-<account id>."
  type        = string
  default     = "fintech"
}

variable "region" {
  description = "Region of the state bucket."
  type        = string
  default     = "eu-central-1"
}
