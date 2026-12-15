output "provisioning_enabled" {
  value     = local.deploy
  sensitive = true
}

output "resource_group_name" {
  value = try(azurerm_resource_group.lab[0].name, null)
}

output "vm_private_ip" {
  description = "IP privado; a VM não possui IP público."
  value       = try(azurerm_network_interface.vm[0].private_ip_address, null)
}

output "bastion_name" {
  value = try(azurerm_bastion_host.lab[0].name, null)
}

output "evidence_disk_id" {
  value = try(azurerm_managed_disk.evidence[0].id, null)
}
