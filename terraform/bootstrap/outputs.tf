output "state_bucket" {
  description = "Put this into terraform/environments/aws/env/*.s3.tfbackend."
  value       = aws_s3_bucket.state.bucket
}

output "state_kms_key_arn" {
  description = "KMS key that encrypts the state objects."
  value       = aws_kms_key.state.arn
}
