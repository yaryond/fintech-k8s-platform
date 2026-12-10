environment = "prod"
region      = "eu-central-1"

repo_url        = "https://github.com/yaryond/fintech-k8s-platform.git"
target_revision = "main"
domain          = "example.com"
acme_email      = "platform@example.com"

# Zone-resilient: one NAT gateway per AZ, on-demand nodes, Multi-AZ database.
single_nat_gateway  = false
node_capacity_type  = "ON_DEMAND"
node_instance_types = ["m6i.xlarge"]
node_min_size       = 3
node_max_size       = 9
node_desired_size   = 3

# Private API endpoint only; reach it through VPN / SSM.
endpoint_public_access = false

db_instance_class        = "db.m7g.large"
db_allocated_storage     = 100
db_multi_az              = true
db_backup_retention_days = 35
db_deletion_protection   = true

log_retention_days = 400
