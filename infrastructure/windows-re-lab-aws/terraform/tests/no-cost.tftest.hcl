mock_provider "aws" {}

run "all_cloud_resources_disabled" {
  command = plan
  assert {
    condition     = output.deployment_enabled == false
    error_message = "Deployment must be disabled."
  }
  assert {
    condition     = length(aws_vpc.lab) == 0
    error_message = "Unexpected resource: aws_vpc.lab"
  }
  assert {
    condition     = length(aws_subnet.private) == 0
    error_message = "Unexpected resource: aws_subnet.private"
  }
  assert {
    condition     = length(aws_route_table.isolated) == 0
    error_message = "Unexpected resource: aws_route_table.isolated"
  }
  assert {
    condition     = length(aws_route_table_association.private) == 0
    error_message = "Unexpected resource: aws_route_table_association.private"
  }
  assert {
    condition     = length(aws_security_group.lab) == 0
    error_message = "Unexpected resource: aws_security_group.lab"
  }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.windows_rdp) == 0
    error_message = "Unexpected resource: aws_vpc_security_group_ingress_rule.windows_rdp"
  }
  assert {
    condition     = length(aws_vpc_security_group_egress_rule.bastion_rdp) == 0
    error_message = "Unexpected resource: aws_vpc_security_group_egress_rule.bastion_rdp"
  }
  assert {
    condition     = length(aws_vpc_security_group_egress_rule.bastion_ssm) == 0
    error_message = "Unexpected resource: aws_vpc_security_group_egress_rule.bastion_ssm"
  }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.endpoints_ssm) == 0
    error_message = "Unexpected resource: aws_vpc_security_group_ingress_rule.endpoints_ssm"
  }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.build_winrm) == 0
    error_message = "Unexpected resource: aws_vpc_security_group_ingress_rule.build_winrm"
  }
  assert {
    condition     = length(aws_vpc_endpoint.ssm) == 0
    error_message = "Unexpected resource: aws_vpc_endpoint.ssm"
  }
  assert {
    condition     = length(aws_iam_role.bastion) == 0
    error_message = "Unexpected resource: aws_iam_role.bastion"
  }
  assert {
    condition     = length(aws_iam_role_policy_attachment.ssm) == 0
    error_message = "Unexpected resource: aws_iam_role_policy_attachment.ssm"
  }
  assert {
    condition     = length(aws_iam_instance_profile.bastion) == 0
    error_message = "Unexpected resource: aws_iam_instance_profile.bastion"
  }
  assert {
    condition     = length(aws_key_pair.windows) == 0
    error_message = "Unexpected resource: aws_key_pair.windows"
  }
  assert {
    condition     = length(aws_instance.windows) == 0
    error_message = "Unexpected resource: aws_instance.windows"
  }
  assert {
    condition     = length(aws_instance.bastion) == 0
    error_message = "Unexpected resource: aws_instance.bastion"
  }
}

run "different_inputs_cannot_unlock_resources" {
  command = plan
  variables {
    windows_ami           = "ami-0123456789abcdef0"
    bastion_ami           = "ami-0123456789abcdef1"
    windows_instance_type = "t3.large"
  }
  assert {
    condition     = output.deployment_enabled == false && length(aws_instance.windows) == 0 && length(aws_instance.bastion) == 0 && length(aws_vpc_endpoint.ssm) == 0
    error_message = "Inputs cannot bypass the cost gate."
  }
}
