data "aws_ssm_parameter" "al2023_ami" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "admin_node" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  name        = "${var.project_name}-mad-admin-node"
  description = "Egress for the MAD bootstrap admin node"
  vpc_id      = var.vpc_id

  egress {
    description     = "DNS (TCP) to Managed AD domain controllers"
    from_port       = 53
    to_port         = 53
    protocol        = "tcp"
    security_groups = [aws_directory_service_directory.this.security_group_id]
  }

  egress {
    description     = "DNS (UDP) to Managed AD domain controllers"
    from_port       = 53
    to_port         = 53
    protocol        = "udp"
    security_groups = [aws_directory_service_directory.this.security_group_id]
  }

  egress {
    description     = "LDAP to Managed AD domain controllers"
    from_port       = 389
    to_port         = 389
    protocol        = "tcp"
    security_groups = [aws_directory_service_directory.this.security_group_id]
  }

  egress {
    description     = "LDAPS to Managed AD domain controllers"
    from_port       = 636
    to_port         = 636
    protocol        = "tcp"
    security_groups = [aws_directory_service_directory.this.security_group_id]
  }

  egress {
    description = "HTTPS to AWS APIs and package repos"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

resource "aws_iam_role" "admin_node" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  name = "${var.project_name}-mad-admin-node"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "admin_node_ssm" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  role       = aws_iam_role.admin_node[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "admin_node_inline" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  name = "mad-bootstrap"
  role = aws_iam_role.admin_node[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [{
        Sid      = "ReadAdminSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.admin.arn
        }, {
        Sid      = "ReadDefaultUserSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.default_user.arn
        }, {
        Sid      = "ResetSeededUserPasswords"
        Effect   = "Allow"
        Action   = ["ds:ResetUserPassword"]
        Resource = "arn:aws:ds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:directory/${aws_directory_service_directory.this.id}"
      }],
      var.create_service_account ? [{
        Sid      = "ReadServiceAccountSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.service_account[0].arn
      }] : [],
      var.bootstrap_stop_after_apply ? [{
        Sid      = "SelfStop"
        Effect   = "Allow"
        Action   = ["ec2:StopInstances"]
        Resource = "*"
      }] : []
    )
  })
}

resource "aws_iam_instance_profile" "admin_node" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  name = "${var.project_name}-mad-admin-node"
  role = aws_iam_role.admin_node[0].name
}

resource "aws_instance" "admin_node" {
  count = var.bootstrap_admin_node_enabled ? 1 : 0

  ami                         = data.aws_ssm_parameter.al2023_ami[0].value
  instance_type               = var.admin_node_instance_type
  subnet_id                   = local.bootstrap_sid
  vpc_security_group_ids      = [aws_security_group.admin_node[0].id]
  iam_instance_profile        = aws_iam_instance_profile.admin_node[0].name
  associate_public_ip_address = false

  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  user_data = templatefile("${path.module}/templates/user-data.sh.tftpl", {
    ldif_content = templatefile(local.ldif_path, {
      DirectoryDomain = local.directory_domain
      OU              = local.ou_short
      DC              = local.dc_chain
    })
    directory_domain           = local.directory_domain
    directory_id               = aws_directory_service_directory.this.id
    ou_short                   = local.ou_short
    dc_chain                   = local.dc_chain
    admin_secret_arn           = aws_secretsmanager_secret.admin.arn
    service_account_secret_arn = var.create_service_account ? aws_secretsmanager_secret.service_account[0].arn : ""
    service_account_name       = var.service_account_name
    create_service_account     = var.create_service_account
    default_user_secret_arn    = aws_secretsmanager_secret.default_user.arn
    region                     = var.aws_region
    stop_after_apply           = var.bootstrap_stop_after_apply
  })

  tags = merge(var.tags, {
    Name = "${var.project_name}-mad-admin-node"
  })

  depends_on = [aws_directory_service_directory.this]
}
