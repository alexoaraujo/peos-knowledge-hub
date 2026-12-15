mock_provider "azurerm" {}

run "defaults_do_not_create_azure_resources" {
  command = plan

  assert {
    condition     = output.provisioning_enabled == false
    error_message = "Provisioning must remain disabled by default."
  }

  assert {
    condition     = length(azurerm_resource_group.lab) == 0
    error_message = "The default plan must not create a Resource Group."
  }
}
