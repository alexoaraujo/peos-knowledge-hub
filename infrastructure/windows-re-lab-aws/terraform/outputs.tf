output "deployment_enabled" {
  value = local.deploy
}
output "windows_private_ip" {
  value = try(aws_instance.windows[0].private_ip, null)
}
output "bastion_instance_id" {
  value = try(aws_instance.bastion[0].id, null)
}
output "packer_subnet_id" {
  value = try(aws_subnet.private["build"].id, null)
}
output "packer_security_group_id" {
  value = try(aws_security_group.lab["build"].id, null)
}
