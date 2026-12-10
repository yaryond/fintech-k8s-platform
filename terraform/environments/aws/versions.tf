terraform {
  # 1.11+: ephemeral resources and write-only attributes keep generated
  # service passwords out of plans and state.
  required_version = ">= 1.11"

  # Partial configuration: terraform init -backend-config=env/<env>.s3.tfbackend
  backend "s3" {}

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}
