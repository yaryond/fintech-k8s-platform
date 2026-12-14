# Native Terraform tests with a mocked AWS provider: no account, no credentials,
# nothing is created. Run with: terraform init && terraform test

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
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
  name        = "test-key"
  description = "Key used by the module tests"
}

run "rotation_on_and_safe_defaults" {
  command = plan

  assert {
    condition     = aws_kms_key.this.enable_key_rotation == true
    error_message = "Key rotation must be enabled."
  }

  assert {
    condition     = aws_kms_key.this.rotation_period_in_days == 365
    error_message = "Keys must rotate yearly."
  }

  assert {
    condition     = aws_kms_key.this.deletion_window_in_days == 30
    error_message = "The default deletion window must be the maximum (30 days)."
  }

  assert {
    condition     = aws_kms_alias.this.name == "alias/test-key"
    error_message = "The alias must be derived from var.name."
  }
}

run "custom_deletion_window" {
  command = plan

  variables {
    deletion_window_in_days = 7
  }

  assert {
    condition     = aws_kms_key.this.deletion_window_in_days == 7
    error_message = "The deletion window must follow the variable."
  }
}

run "rejects_deletion_window_below_7_days" {
  command = plan

  variables {
    deletion_window_in_days = 3
  }

  expect_failures = [var.deletion_window_in_days]
}

run "rejects_deletion_window_above_30_days" {
  command = plan

  variables {
    deletion_window_in_days = 45
  }

  expect_failures = [var.deletion_window_in_days]
}
