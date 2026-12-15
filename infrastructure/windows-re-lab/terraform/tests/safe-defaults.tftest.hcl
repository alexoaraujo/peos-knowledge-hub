mock_provider "azurerm" {}

run "defaults_do_not_create_azure_resources" {
  command = plan

  assert {
    condition     = output.provisioning_enabled == false
    error_message = "Provisioning must remain disabled by default."
  }

  assert {
    condition     = length(azurerm_resource_group.lab) == 0 && length(azurerm_shared_image_gallery.lab) == 0 && length(azurerm_shared_image.windows) == 0
    error_message = "The default plan must not create a Resource Group or Compute Gallery."
  }
}

run "approval_without_phrase_is_rejected" {
  command = plan

  variables {
    provisioning_approved = true
    admin_password        = "MockOnly-Password-123456789!"
  }

  expect_failures = [var.provisioning_approval_phrase]
}

run "legacy_managed_image_is_rejected" {
  command = plan

  variables {
    custom_image_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example/providers/Microsoft.Compute/images/legacy"
  }

  expect_failures = [var.custom_image_id]
}

run "free_only_blocks_legacy_paid_topology_even_with_approval" {
  command = plan

  variables {
    provisioning_approved        = true
    provisioning_approval_phrase = "I_AUTHORIZE_BILLABLE_AZURE_RESOURCES"
    admin_password               = "MockOnly-Password-123456789!"
  }

  assert {
    condition     = output.provisioning_enabled == false
    error_message = "FREE_ONLY cannot enable the legacy paid topology."
  }

  assert {
    condition     = length(azurerm_resource_group.lab) == 0
    error_message = "FREE_ONLY must block azurerm_resource_group.lab."
  }

  assert {
    condition     = length(azurerm_resource_group.packer) == 0
    error_message = "FREE_ONLY must block azurerm_resource_group.packer."
  }

  assert {
    condition     = length(azurerm_virtual_network.lab) == 0
    error_message = "FREE_ONLY must block azurerm_virtual_network.lab."
  }

  assert {
    condition     = length(azurerm_subnet.bastion) == 0
    error_message = "FREE_ONLY must block azurerm_subnet.bastion."
  }

  assert {
    condition     = length(azurerm_subnet.vm) == 0
    error_message = "FREE_ONLY must block azurerm_subnet.vm."
  }

  assert {
    condition     = length(azurerm_subnet.packer) == 0
    error_message = "FREE_ONLY must block azurerm_subnet.packer."
  }

  assert {
    condition     = length(azurerm_subnet.runner) == 0
    error_message = "FREE_ONLY must block azurerm_subnet.runner."
  }

  assert {
    condition     = length(azurerm_network_security_group.vm) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_group.vm."
  }

  assert {
    condition     = length(azurerm_network_security_rule.vm_rdp_bastion) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.vm_rdp_bastion."
  }

  assert {
    condition     = length(azurerm_network_security_rule.vm_deny_vnet) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.vm_deny_vnet."
  }

  assert {
    condition     = length(azurerm_network_security_rule.vm_allow_vnet_out) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.vm_allow_vnet_out."
  }

  assert {
    condition     = length(azurerm_network_security_rule.vm_allow_internet_out) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.vm_allow_internet_out."
  }

  assert {
    condition     = length(azurerm_network_security_rule.vm_deny_internet_out) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.vm_deny_internet_out."
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.vm) == 0
    error_message = "FREE_ONLY must block azurerm_subnet_network_security_group_association.vm."
  }

  assert {
    condition     = length(azurerm_network_security_group.packer) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_group.packer."
  }

  assert {
    condition     = length(azurerm_network_security_rule.packer_winrm_runner) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.packer_winrm_runner."
  }

  assert {
    condition     = length(azurerm_network_security_rule.packer_deny_vnet) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.packer_deny_vnet."
  }

  assert {
    condition     = length(azurerm_network_security_rule.packer_allow_vnet_out) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.packer_allow_vnet_out."
  }

  assert {
    condition     = length(azurerm_network_security_rule.packer_deny_internet_out) == 0
    error_message = "FREE_ONLY must block azurerm_network_security_rule.packer_deny_internet_out."
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.packer) == 0
    error_message = "FREE_ONLY must block azurerm_subnet_network_security_group_association.packer."
  }

  assert {
    condition     = length(azurerm_public_ip.bastion) == 0
    error_message = "FREE_ONLY must block azurerm_public_ip.bastion."
  }

  assert {
    condition     = length(azurerm_bastion_host.lab) == 0
    error_message = "FREE_ONLY must block azurerm_bastion_host.lab."
  }

  assert {
    condition     = length(azurerm_network_interface.vm) == 0
    error_message = "FREE_ONLY must block azurerm_network_interface.vm."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.lab) == 0
    error_message = "FREE_ONLY must block azurerm_windows_virtual_machine.lab."
  }

  assert {
    condition     = length(azurerm_managed_disk.evidence) == 0
    error_message = "FREE_ONLY must block azurerm_managed_disk.evidence."
  }

  assert {
    condition     = length(azurerm_virtual_machine_data_disk_attachment.evidence) == 0
    error_message = "FREE_ONLY must block azurerm_virtual_machine_data_disk_attachment.evidence."
  }

  assert {
    condition     = length(azurerm_shared_image_gallery.lab) == 0
    error_message = "FREE_ONLY must block azurerm_shared_image_gallery.lab."
  }

  assert {
    condition     = length(azurerm_shared_image.windows) == 0
    error_message = "FREE_ONLY must block azurerm_shared_image.windows."
  }
}
