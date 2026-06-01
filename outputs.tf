output "vpc_id" {
  description = "ID of the VPC."
  value       = module.network.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = module.network.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = module.network.private_subnet_ids
}

output "directory_id" {
  description = "ID of the Managed Microsoft AD."
  value       = module.managed_ad.directory_id
}

output "directory_domain" {
  description = "Fully-qualified domain name of the Managed Microsoft AD."
  value       = module.managed_ad.directory_domain
}

output "directory_dns_ip_addresses" {
  description = "DNS IP addresses of the Managed Microsoft AD domain controllers."
  value       = module.managed_ad.directory_dns_ip_addresses
}

output "directory_security_group_id" {
  description = "Security group created by AWS for the directory's domain controllers."
  value       = module.managed_ad.directory_security_group_id
}

output "directory_admin_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the directory Admin credentials."
  value       = module.managed_ad.directory_admin_secret_arn
}

output "service_account_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the service account credentials."
  value       = module.managed_ad.service_account_secret_arn
}

output "service_account_dn" {
  description = "Distinguished name of the service account."
  value       = module.managed_ad.service_account_dn
}

output "default_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the default seeded-user password."
  value       = module.managed_ad.default_user_secret_arn
}

output "admin_node_instance_id" {
  description = "Instance ID of the bootstrap admin node."
  value       = module.managed_ad.admin_node_instance_id
}
