resource "azurerm_shared_image_gallery" "lab" {
  count               = local.deploy ? 1 : 0
  name                = "gal_winre_lab"
  resource_group_name = azurerm_resource_group.lab[0].name
  location            = var.location
  tags                = local.tags

  lifecycle { prevent_destroy = true }
}

resource "azurerm_shared_image" "windows" {
  count                    = local.deploy ? 1 : 0
  name                     = "winre-windows-server-2022"
  gallery_name             = azurerm_shared_image_gallery.lab[0].name
  resource_group_name      = azurerm_resource_group.lab[0].name
  location                 = var.location
  os_type                  = "Windows"
  hyper_v_generation       = "V2"
  trusted_launch_supported = true
  specialized              = false
  tags                     = local.tags

  identifier {
    publisher = "PEOS"
    offer     = "WindowsReverseEngineeringLab"
    sku       = "WindowsServer2022"
  }

  lifecycle { prevent_destroy = true }
}
