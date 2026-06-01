# AWS Managed Microsoft AD — Terraform module

Reusable Terraform module for AWS Managed Microsoft AD with first-boot
LDIF seeding via a Linux bootstrap EC2.

The reusable module lives at [`modules/managed-ad/`](./modules/managed-ad).
The repo root is a working example that wires it together with the
[`terraform-network-basic`](https://github.com/dmorand17/terraform-network-basic)
network module via the `envs/<env>/` config files.

This was extracted from a hybrid-MAD test harness used to drive
[Research and Engineering Studio (RES)](https://docs.aws.amazon.com/res/)
deployments against a simulated on-prem directory.

## What you get

- AWS Managed Microsoft AD in a private-subnet pair (different AZs).
- Secrets Manager secrets for Admin, ServiceAccount, and seeded-user
  passwords.
- VPC DHCP options pointing at the directory.
- Bootstrap Amazon Linux 2023 EC2 (SSM-managed) that on first boot:
  - Applies an LDIF (default: bundled `ad-users-groups.ldif` with sample
    users, groups, OUs, and a `RES` OU) via `ldapmodify`.
  - Creates the `ServiceAccount` user, sets its password, and adds it to
    `AWS Delegated Administrators`.
  - Resets passwords on the seeded users to enable them.
  - Stops itself after success (re-runnable via SSM).

See [`modules/managed-ad/README.md`](./modules/managed-ad/README.md) for
module-level details.

## Prerequisites

- AWS CLI configured.
- Terraform >= 1.0.
- An S3 bucket for Terraform state.

```bash
AWS_REGION="us-east-1"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="tfstate-${ACCOUNT_ID}-${AWS_REGION}-an"

aws s3api create-bucket \
--bucket "${BUCKET}" \
--bucket-namespace account-regional \
--region "${AWS_REGION}"

aws s3api put-bucket-versioning \
--bucket "${BUCKET}" \
--versioning-configuration Status=Enabled \
--region "${AWS_REGION}"
```

## Usage (root example)

Per-environment configuration lives under `envs/<env>/`. An example is
checked in at `envs/example/`. Copy it into a new env directory, edit
values, and run:

```bash
terraform init -backend-config=envs/<env>/backend.config
terraform plan -var-file=envs/<env>/terraform.tfvars
terraform apply -var-file=envs/<env>/terraform.tfvars
```

## Outputs

```bash
terraform output directory_id
terraform output directory_domain
terraform output directory_dns_ip_addresses
terraform output directory_admin_secret_arn
terraform output service_account_secret_arn
terraform output service_account_dn
terraform output admin_node_instance_id
```

Retrieve the Admin or ServiceAccount credential JSON:

```bash
aws secretsmanager get-secret-value \
  --secret-id "$(terraform output -raw directory_admin_secret_arn)" \
  --query SecretString --output text

aws secretsmanager get-secret-value \
  --secret-id "$(terraform output -raw service_account_secret_arn)" \
  --query SecretString --output text
```

## Re-running the LDIF

```bash
INSTANCE_ID=$(terraform output -raw admin_node_instance_id)
aws ec2 start-instances --instance-ids "$INSTANCE_ID"
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"

aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["/usr/local/bin/run-ldif.sh"]'
```

Editing the LDIF and re-applying replaces the admin node (user-data hash
changes) and re-runs the seed. `ldapmodify -c` swallows
`Already exists (68)`, so re-runs are idempotent.

## Using the module directly

```hcl
module "mad" {
  source = "github.com/<you>/terraform-managed-ad//modules/managed-ad?ref=main"

  project_name = "research-sandbox"
  aws_region   = "us-east-1"

  vpc_id     = module.network.vpc_id
  subnet_ids = slice(module.network.private_subnet_ids, 0, 2)
  vpc_cidr   = module.network.vpc_cidr_block

  directory_name = "corp.example.com"
}
```

For production, pin the source to a tag or commit SHA:

```hcl
source = "github.com/<you>/terraform-managed-ad//modules/managed-ad?ref=<sha-or-tag>"
```
