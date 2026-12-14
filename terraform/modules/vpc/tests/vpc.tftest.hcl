# Native Terraform tests with a mocked AWS provider: no account, no credentials,
# nothing is created. Run with: terraform init && terraform test

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name                 = "test"
  cidr                 = "10.0.0.0/16"
  flow_log_kms_key_arn = "arn:aws:kms:eu-central-1:123456789012:key/00000000-0000-0000-0000-000000000000"
}

run "three_azs_by_default" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3 && length(aws_subnet.database) == 3
    error_message = "Expected 3 public, 3 private and 3 database subnets."
  }

  assert {
    condition     = toset([for s in aws_subnet.private : s.availability_zone]) == toset(["eu-central-1a", "eu-central-1b", "eu-central-1c"])
    error_message = "Private subnets must be spread across all three AZs."
  }

  assert {
    condition     = [for s in aws_subnet.private : s.cidr_block] == ["10.0.16.0/20", "10.0.32.0/20", "10.0.48.0/20"]
    error_message = "Private subnets must be the large /20 blocks (pods get VPC IPs)."
  }

  assert {
    condition     = [for s in aws_subnet.database : s.cidr_block] == ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
    error_message = "Database subnets must not overlap the public or private ranges."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Instances must never get a public IP automatically."
  }
}

run "flow_logs_enabled_and_encrypted" {
  command = plan

  assert {
    condition     = aws_flow_log.this.traffic_type == "ALL"
    error_message = "Flow logs must capture all traffic."
  }

  assert {
    condition     = aws_cloudwatch_log_group.flow_logs.kms_key_id == var.flow_log_kms_key_arn
    error_message = "The flow log group must be encrypted with the given KMS key."
  }

  assert {
    condition     = aws_cloudwatch_log_group.flow_logs.retention_in_days == 365
    error_message = "Flow logs must be kept for 365 days by default."
  }
}

run "routing" {
  command = plan

  assert {
    condition     = length(aws_route_table_association.database) == 3
    error_message = "Every database subnet must use the isolated database route table (no default route)."
  }

  assert {
    condition     = length(aws_route.private_nat) == 3
    error_message = "Each private route table needs a default route through a NAT gateway."
  }
}

run "single_nat_by_default" {
  command = plan

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Dev default is one shared NAT gateway."
  }
}

run "nat_per_az_when_requested" {
  command = plan

  variables {
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3
    error_message = "Prod mode needs one NAT gateway per AZ."
  }
}

run "two_azs" {
  command = plan

  variables {
    az_count = 2
  }

  assert {
    condition     = length(aws_subnet.private) == 2 && length(aws_subnet.database) == 2
    error_message = "az_count = 2 must create two subnets per tier."
  }
}

run "rejects_vpc_smaller_than_16" {
  command = plan

  variables {
    cidr = "10.0.0.0/20"
  }

  expect_failures = [var.cidr]
}

run "rejects_single_az" {
  command = plan

  variables {
    az_count = 1
  }

  expect_failures = [var.az_count]
}
