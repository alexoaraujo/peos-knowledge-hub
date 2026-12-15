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
