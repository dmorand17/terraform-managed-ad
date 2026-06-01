variable "project_name" {
  description = "Name used as a prefix for resource names (security groups, IAM roles, secrets)."
  type        = string
}

variable "aws_region" {
  description = "AWS region. Used to scope IAM policy resources for ds:ResetUserPassword."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID to deploy the directory and bootstrap node into."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs the Managed Microsoft AD will be placed in. Exactly two subnets in different AZs are required by AWS."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) == 2
    error_message = "subnet_ids must contain exactly two subnet IDs in different AZs."
  }
}

variable "bootstrap_subnet_id" {
  description = "Subnet ID for the bootstrap admin EC2. Should be a private subnet with NAT egress so the instance can reach AWS APIs and package repos."
  type        = string
  default     = null
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC. Added to the directory security group as ingress so domain members in the VPC can reach the DCs."
  type        = string
}

variable "directory_name" {
  description = "Fully qualified domain name for the Managed Microsoft AD (e.g. corp.example.com)."
  type        = string
}

variable "directory_short_name" {
  description = "NetBIOS name for the directory (e.g. CORP). Optional; AWS derives one from directory_name if omitted."
  type        = string
  default     = null
}

variable "directory_edition" {
  description = "Edition of the Managed Microsoft AD (Standard or Enterprise)."
  type        = string
  default     = "Standard"
  validation {
    condition     = contains(["Standard", "Enterprise"], var.directory_edition)
    error_message = "directory_edition must be Standard or Enterprise."
  }
}

variable "manage_dhcp_options" {
  description = "Create and associate a DHCP options set on var.vpc_id pointing DNS at the directory."
  type        = bool
  default     = true
}

variable "create_service_account" {
  description = "Create a directory service account with admin-level rights (member of AWS Delegated Administrators)."
  type        = bool
  default     = true
}

variable "service_account_name" {
  description = "sAMAccountName / cn for the service account."
  type        = string
  default     = "ServiceAccount"
}

variable "bootstrap_admin_node_enabled" {
  description = "Launch the Linux admin EC2 that applies the LDIF and creates the service account at first boot."
  type        = bool
  default     = true
}

variable "bootstrap_stop_after_apply" {
  description = "Stop the admin EC2 after first-boot bootstrap completes. Start it via SSM to re-run the LDIF."
  type        = bool
  default     = true
}

variable "admin_node_instance_type" {
  description = "Instance type for the bootstrap admin EC2."
  type        = string
  default     = "t3.small"
}

variable "ldif_path" {
  description = "Path to the LDIF file rendered and applied by the bootstrap node. Defaults to the bundled seed file in the module. The file is processed via templatefile() with variables DirectoryDomain, OU, DC available."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to module-created resources that support them."
  type        = map(string)
  default     = {}
}
