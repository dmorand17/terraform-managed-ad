# Managed AD module

Provisions an AWS Managed Microsoft AD into an existing VPC and (optionally)
runs a Linux bootstrap EC2 that applies an LDIF seed and creates a service
account.

## What it creates

- AWS Managed Microsoft AD (`MicrosoftAD`) in the supplied VPC/subnets.
- Secrets Manager secrets for: directory Admin password, optional
  ServiceAccount credentials, and a default password used to enable the
  seeded users.
- VPC DHCP options set pointing DNS at the directory (optional, on by
  default).
- VPC ingress rule on the directory's auto-created security group for the
  supplied `vpc_cidr`.
- Bootstrap EC2 (Amazon Linux 2023, private subnet, SSM-managed) that on
  first boot:
  - Applies the LDIF (default: `files/ad-users-groups.ldif`) via
    `ldapmodify`.
  - Creates the service account, sets its password via
    `ds:ResetUserPassword`, and adds it to `AWS Delegated Administrators`.
  - Resets seeded user passwords to the default-user secret value (so they
    are enabled).
  - Stops itself when `bootstrap_stop_after_apply = true`.

## Inputs

See [`variables.tf`](./variables.tf). Required:

- `project_name`, `aws_region`
- `vpc_id`, `subnet_ids` (exactly two, in different AZs), `vpc_cidr`
- `directory_name`

## Outputs

See [`outputs.tf`](./outputs.tf). Notable:

- `directory_id`, `directory_domain`, `directory_dns_ip_addresses`
- `directory_security_group_id`
- `directory_admin_secret_arn`, `service_account_secret_arn`,
  `default_user_secret_arn`
- `admin_node_instance_id` — for SSM `send-command` re-runs

## Usage

```hcl
module "mad" {
  source = "github.com/<you>/terraform-managed-ad//modules/managed-ad?ref=main"

  project_name = "research-sandbox"
  aws_region   = "us-east-1"

  vpc_id     = module.network.vpc_id
  subnet_ids = slice(module.network.private_subnet_ids, 0, 2)
  vpc_cidr   = module.network.vpc_cidr_block

  directory_name       = "corp.example.com"
  directory_short_name = "CORP"
  directory_edition    = "Standard"

  create_service_account = true
}
```

## Custom LDIF

Set `ldif_path` to your own file. The template variables available inside
the LDIF are:

- `${DirectoryDomain}` — e.g. `corp.example.com`
- `${OU}` — uppercased first label, e.g. `CORP`
- `${DC}` — comma-joined `DC` chain, e.g. `corp,example,com`

```hcl
module "mad" {
  # ...
  ldif_path = "${path.root}/seed/users.ldif"
}
```

## Re-running the LDIF

The admin node drops `/usr/local/bin/run-ldif.sh` on first boot. To
re-apply without an instance refresh:

```bash
INSTANCE_ID=$(terraform output -raw admin_node_instance_id)
aws ec2 start-instances --instance-ids "$INSTANCE_ID"
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"

aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["/usr/local/bin/run-ldif.sh"]'
```

## Caveats

- Bulk LDIF users have no `unicodePwd` set on add; the bootstrap node
  resets each one to the default-user password to enable them. Only the
  service account is enabled directly via the `ds` API.
- The bootstrap uses `LDAPTLS_REQCERT=never` for LDAPS during first boot
  (acceptable inside the VPC). Tighten by capturing the directory CA into
  Secrets Manager later.
- `ServiceAccount` is added to `AWS Delegated Administrators`. AWS reserves
  `Domain Admins` / `Enterprise Admins` and disallows third-party
  membership.
- Two private subnets in different AZs are required by the AWS Directory
  Service.
- The bootstrap subnet must have egress to AWS APIs (e.g. via NAT) so the
  node can reach Secrets Manager, Directory Service, and SSM.
