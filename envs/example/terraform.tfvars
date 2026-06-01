aws_region   = "us-east-1"
project_name = "managed-ad"
vpc_cidr     = "172.16.0.0/16"

public_subnet_count  = 2
private_subnet_count = 2

directory_name       = "corp.example.com"
directory_short_name = "CORP"
directory_edition    = "Standard"

create_service_account = true
service_account_name   = "ServiceAccount"

bootstrap_admin_node_enabled = true
bootstrap_stop_after_apply   = true

tags = {
  environment = "dev"
  managed-by  = "terraform"
}
