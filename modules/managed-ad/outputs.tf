output "directory_id" {
  description = "ID of the Managed Microsoft AD."
  value       = aws_directory_service_directory.this.id
}

output "directory_domain" {
  description = "Fully-qualified domain name of the Managed Microsoft AD."
  value       = aws_directory_service_directory.this.name
}

output "directory_dns_ip_addresses" {
  description = "DNS IP addresses of the Managed Microsoft AD domain controllers."
  value       = aws_directory_service_directory.this.dns_ip_addresses
}

output "directory_security_group_id" {
  description = "Security group created by AWS for the directory's domain controllers."
  value       = aws_directory_service_directory.this.security_group_id
}

output "directory_admin_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the directory Admin credentials."
  value       = aws_secretsmanager_secret.admin.arn
}

output "default_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the default password applied to seeded users."
  value       = aws_secretsmanager_secret.default_user.arn
}

output "service_account_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the service account credentials (null when disabled)."
  value       = try(aws_secretsmanager_secret.service_account[0].arn, null)
}

output "service_account_dn" {
  description = "Distinguished name of the service account (null when disabled)."
  value       = var.create_service_account ? local.service_account_dn : null
}

output "admin_node_instance_id" {
  description = "Instance ID of the bootstrap admin node (null when disabled). Use with SSM Run Command to re-run the LDIF."
  value       = try(aws_instance.admin_node[0].id, null)
}

output "dhcp_options_id" {
  description = "ID of the DHCP options set associated with the VPC (null when manage_dhcp_options is false)."
  value       = try(aws_vpc_dhcp_options.mad[0].id, null)
}
