data "aws_caller_identity" "current" {}

resource "random_password" "admin" {
  length           = 32
  special          = true
  override_special = "!@#$%^&*()-_=+[]{}"
}

resource "aws_secretsmanager_secret" "admin" {
  name        = "${var.project_name}/mad/admin-password"
  description = "Managed Microsoft AD admin password for ${var.directory_name}"
  tags        = var.tags
}

resource "aws_secretsmanager_secret_version" "admin" {
  secret_id = aws_secretsmanager_secret.admin.id
  secret_string = jsonencode({
    username = "Admin"
    password = random_password.admin.result
    domain   = var.directory_name
  })
}

resource "aws_directory_service_directory" "this" {
  name                         = var.directory_name
  short_name                   = var.directory_short_name
  edition                      = var.directory_edition
  type                         = "MicrosoftAD"
  password                     = random_password.admin.result
  description                  = "Managed Microsoft AD for ${var.project_name}"
  enable_directory_data_access = true

  vpc_settings {
    vpc_id     = var.vpc_id
    subnet_ids = var.subnet_ids
  }

  tags = var.tags
}

resource "aws_security_group_rule" "ad_ingress_from_vpc" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = [var.vpc_cidr]
  security_group_id = aws_directory_service_directory.this.security_group_id
  description       = "VPC to AD (LDAP, Kerberos, DNS, SMB)"
}

resource "aws_vpc_dhcp_options" "mad" {
  count = var.manage_dhcp_options ? 1 : 0

  domain_name = aws_directory_service_directory.this.name
  domain_name_servers = concat(
    tolist(aws_directory_service_directory.this.dns_ip_addresses),
    ["AmazonProvidedDNS"],
  )

  tags = merge(var.tags, {
    Name = "${var.project_name}-mad-dhcp"
  })
}

resource "aws_vpc_dhcp_options_association" "mad" {
  count = var.manage_dhcp_options ? 1 : 0

  vpc_id          = var.vpc_id
  dhcp_options_id = aws_vpc_dhcp_options.mad[0].id
}

locals {
  directory_domain   = aws_directory_service_directory.this.name
  ou_short           = upper(split(".", aws_directory_service_directory.this.name)[0])
  dc_chain           = join(",dc=", split(".", aws_directory_service_directory.this.name))
  service_account_dn = "cn=${var.service_account_name},OU=Users,OU=${local.ou_short},DC=${local.dc_chain}"

  ldif_path     = coalesce(var.ldif_path, "${path.module}/files/ad-users-groups.ldif")
  bootstrap_sid = coalesce(var.bootstrap_subnet_id, var.subnet_ids[0])
}

resource "random_password" "service_account" {
  count = var.create_service_account ? 1 : 0

  length           = 32
  special          = true
  override_special = "!@#$%^&*()-_=+[]{}"
}

resource "aws_secretsmanager_secret" "service_account" {
  count = var.create_service_account ? 1 : 0

  name        = "${var.project_name}/mad/service-account"
  description = "Service account credentials for ${var.directory_name}"
  tags        = var.tags
}

resource "aws_secretsmanager_secret_version" "service_account" {
  count = var.create_service_account ? 1 : 0

  secret_id = aws_secretsmanager_secret.service_account[0].id
  secret_string = jsonencode({
    username = var.service_account_name
    password = random_password.service_account[0].result
    domain   = var.directory_name
    dn       = local.service_account_dn
  })
}

resource "random_password" "default_user" {
  length           = 20
  special          = true
  override_special = "!@#$%^&*()-_=+[]{}"
}

resource "aws_secretsmanager_secret" "default_user" {
  name        = "${var.project_name}/mad/default-user-password"
  description = "Default password applied to seeded directory users for ${var.directory_name}"
  tags        = var.tags
}

resource "aws_secretsmanager_secret_version" "default_user" {
  secret_id = aws_secretsmanager_secret.default_user.id
  secret_string = jsonencode({
    password = random_password.default_user.result
    domain   = var.directory_name
  })
}
