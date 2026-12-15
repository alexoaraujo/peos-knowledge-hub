locals {
  # FREE_ONLY / PLAN_ONLY: a separate reviewed change and explicit user
  # authorization are required before any cloud resource can be enabled.
  deploy = false
  tags   = {
    Project   = "PEOS-Windows-RE-Lab"
    ManagedBy = "Terraform"
    Mode      = "PLAN_ONLY"
  }
}

resource "aws_vpc" "lab" {
  count                = local.deploy ? 1 : 0
  cidr_block           = "10.43.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = local.tags
}

resource "aws_subnet" "private" {
  for_each = local.deploy ? {
    windows   = "10.43.1.0/24"
    bastion   = "10.43.2.0/24"
    endpoints = "10.43.3.0/24"
    build     = "10.43.4.0/24"
    runner    = "10.43.5.0/24"
  } : {}
  vpc_id                  = aws_vpc.lab[0].id
  cidr_block              = each.value
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false
  tags                    = merge(local.tags, { Name = each.key })
}

resource "aws_route_table" "isolated" {
  count  = local.deploy ? 1 : 0
  vpc_id = aws_vpc.lab[0].id
  tags   = local.tags
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.isolated[0].id
}

resource "aws_security_group" "lab" {
  for_each    = local.deploy ? toset(["windows", "bastion", "endpoints", "build"]) : toset([])
  name        = "peos-winre-${each.key}"
  description = "Isolated lab: ${each.key}"
  vpc_id      = aws_vpc.lab[0].id
  tags        = local.tags
  # AWS default allow-all outbound rule is removed by the provider.
  # Rules below are the only declared exceptions.
}

resource "aws_vpc_security_group_ingress_rule" "windows_rdp" {
  count                        = local.deploy ? 1 : 0
  security_group_id            = aws_security_group.lab["windows"].id
  referenced_security_group_id = aws_security_group.lab["bastion"].id
  ip_protocol                  = "tcp"
  from_port                    = 3389
  to_port                      = 3389
}

resource "aws_vpc_security_group_egress_rule" "bastion_rdp" {
  count                        = local.deploy ? 1 : 0
  security_group_id            = aws_security_group.lab["bastion"].id
  referenced_security_group_id = aws_security_group.lab["windows"].id
  ip_protocol                  = "tcp"
  from_port                    = 3389
  to_port                      = 3389
}

resource "aws_vpc_security_group_egress_rule" "bastion_ssm" {
  count                        = local.deploy ? 1 : 0
  security_group_id            = aws_security_group.lab["bastion"].id
  referenced_security_group_id = aws_security_group.lab["endpoints"].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "endpoints_ssm" {
  count                        = local.deploy ? 1 : 0
  security_group_id            = aws_security_group.lab["endpoints"].id
  referenced_security_group_id = aws_security_group.lab["bastion"].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "build_winrm" {
  count             = local.deploy ? 1 : 0
  security_group_id = aws_security_group.lab["build"].id
  cidr_ipv4         = "10.43.5.0/24"
  ip_protocol       = "tcp"
  from_port         = 5986
  to_port           = 5986
}

resource "aws_vpc_endpoint" "ssm" {
  for_each            = local.deploy ? toset(["ssm", "ssmmessages"]) : toset([])
  vpc_id              = aws_vpc.lab[0].id
  service_name        = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private["endpoints"].id]
  security_group_ids  = [aws_security_group.lab["endpoints"].id]
  private_dns_enabled = true
  tags                = local.tags
}

resource "aws_iam_role" "bastion" {
  count              = local.deploy ? 1 : 0
  name               = "peos-winre-bastion"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count      = local.deploy ? 1 : 0
  role       = aws_iam_role.bastion[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "bastion" {
  count = local.deploy ? 1 : 0
  name  = "peos-winre-bastion"
  role  = aws_iam_role.bastion[0].name
}

resource "aws_key_pair" "windows" {
  count      = local.deploy ? 1 : 0
  key_name   = "peos-winre-windows"
  public_key = var.windows_public_key
}

resource "aws_instance" "windows" {
  count                       = local.deploy ? 1 : 0
  ami                         = var.windows_ami
  instance_type               = var.windows_instance_type
  subnet_id                   = aws_subnet.private["windows"].id
  vpc_security_group_ids      = [aws_security_group.lab["windows"].id]
  associate_public_ip_address = false
  key_name                    = aws_key_pair.windows[0].key_name
  disable_api_termination     = true
  monitoring                  = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }
  credit_specification {
    cpu_credits = "standard"
  }
  root_block_device {
    encrypted             = true
    volume_type           = "gp3"
    volume_size           = var.windows_root_gib
    delete_on_termination = false
  }
  tags = merge(local.tags, { Name = "peos-winre-windows" })
  lifecycle {
    prevent_destroy = true
    precondition {
      condition     = var.windows_ami != "ami-00000000000000000" && length(var.windows_public_key) > 0
      error_message = "Verify an approved Windows AMI and supply the RSA public key."
    }
  }
  depends_on = [aws_route_table_association.private, aws_vpc_security_group_ingress_rule.windows_rdp]
}

resource "aws_instance" "bastion" {
  count                       = local.deploy ? 1 : 0
  ami                         = var.bastion_ami
  instance_type               = var.bastion_instance_type
  subnet_id                   = aws_subnet.private["bastion"].id
  vpc_security_group_ids      = [aws_security_group.lab["bastion"].id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.bastion[0].name
  monitoring                  = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }
  credit_specification {
    cpu_credits = "standard"
  }
  root_block_device {
    encrypted             = true
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
  }
  tags = merge(local.tags, { Name = "peos-winre-bastion" })
  lifecycle {
    precondition {
      condition     = var.bastion_ami != "ami-00000000000000000"
      error_message = "Verify an approved AL2023 AMI with SSM Agent."
    }
  }
  depends_on = [aws_iam_role_policy_attachment.ssm, aws_vpc_endpoint.ssm, aws_route_table_association.private, aws_vpc_security_group_egress_rule.bastion_ssm, aws_vpc_security_group_ingress_rule.endpoints_ssm]
}
