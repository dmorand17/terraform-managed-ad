variable "aws_region" {
  description = "AWS region to deploy resources."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project, used for resource naming and as a default tag."
  type        = string
  default     = "managed-ad"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_count" {
  description = "Number of public subnets to create."
  type        = number
  default     = 2
}

variable "private_subnet_count" {
  description = "Number of private subnets to create. Must be >= 2 (Managed AD requires two subnets in different AZs)."
  type        = number
  default     = 2
  validation {
    condition     = var.private_subnet_count >= 2
    error_message = "private_subnet_count must be >= 2 (Managed AD requires two private subnets in different AZs)."
  }
}

variable "directory_name" {
  description = "Fully qualified domain name for the Managed Microsoft AD."
  type        = string
}

variable "directory_short_name" {
  description = "NetBIOS name for the directory."
  type        = string
  default     = null
}

variable "directory_edition" {
  description = "Edition of the Managed Microsoft AD (Standard or Enterprise)."
  type        = string
  default     = "Standard"
}

variable "create_service_account" {
  description = "Create a directory service account with admin-level rights."
  type        = bool
  default     = true
}

variable "service_account_name" {
  description = "sAMAccountName / cn for the service account."
  type        = string
  default     = "ServiceAccount"
}

variable "bootstrap_admin_node_enabled" {
  description = "Launch the bootstrap admin EC2."
  type        = bool
  default     = true
}

variable "bootstrap_stop_after_apply" {
  description = "Stop the admin EC2 after first-boot bootstrap completes."
  type        = bool
  default     = true
}

variable "admin_node_instance_type" {
  description = "Instance type for the bootstrap admin EC2."
  type        = string
  default     = "t3.small"
}

variable "ldif_path" {
  description = "Override path to the LDIF seed file. Defaults to the bundled file in the module."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied as provider default tags. The module also tags resources that support tags."
  type        = map(string)
  default = {
    environment = "dev"
    managed-by  = "terraform"
  }
}
