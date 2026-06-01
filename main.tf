module "network" {
  source = "github.com/dmorand17/terraform-network-basic//modules/network?ref=main"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  public_subnet_count  = var.public_subnet_count
  private_subnet_count = var.private_subnet_count
  tags                 = var.tags
}

module "managed_ad" {
  source = "./modules/managed-ad"

  project_name = var.project_name
  aws_region   = var.aws_region

  vpc_id     = module.network.vpc_id
  subnet_ids = slice(module.network.private_subnet_ids, 0, 2)
  vpc_cidr   = module.network.vpc_cidr_block

  directory_name       = var.directory_name
  directory_short_name = var.directory_short_name
  directory_edition    = var.directory_edition

  create_service_account = var.create_service_account
  service_account_name   = var.service_account_name

  bootstrap_admin_node_enabled = var.bootstrap_admin_node_enabled
  bootstrap_stop_after_apply   = var.bootstrap_stop_after_apply
  admin_node_instance_type     = var.admin_node_instance_type

  ldif_path = var.ldif_path

  tags = var.tags
}
