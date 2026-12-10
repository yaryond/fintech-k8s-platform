environment = "dev"
region      = "eu-central-1"

repo_url        = "https://github.com/yaryond/fintech-k8s-platform.git"
target_revision = "main"
domain          = "dev.example.com"
acme_email      = "platform@example.com"

# Cost-optimised: one NAT gateway, small spot nodes, single-AZ database.
single_nat_gateway = true
node_capacity_type = "SPOT"
node_instance_types = [
  "m6i.large",
  "m6a.large",
  "m7i.large",
]
node_min_size     = 2
node_max_size     = 4
node_desired_size = 2

# Public API endpoint, restricted to one IP (replace with your VPN / office egress IP).
endpoint_public_access = true
public_access_cidrs    = ["203.0.113.10/32"]

db_instance_class        = "db.t4g.medium"
db_multi_az              = false
db_backup_retention_days = 7
db_deletion_protection   = false

log_retention_days = 90
