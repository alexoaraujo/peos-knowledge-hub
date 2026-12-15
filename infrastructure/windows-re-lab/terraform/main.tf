locals {
  deploy = var.provisioning_approved && var.provisioning_approval_phrase == "I_AUTHORIZE_BILLABLE_AZURE_RESOURCES"
  tags = {
    Project     = "PEOS-Knowledge-Hub"
    Workload    = "Windows-Reverse-Engineering-Lab"
    Environment = "Lab"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_resource_group" "lab" {
  count    = local.deploy ? 1 : 0
  name     = "rg-winre-lab"
  location = var.location
  tags     = local.tags
  lifecycle { prevent_destroy = true }
}

resource "azurerm_resource_group" "packer" {
  count    = local.deploy ? 1 : 0
  name     = "rg-winre-lab-packer"
  location = var.location
  tags     = merge(local.tags, { Purpose = "Packer-Build" })
  lifecycle { prevent_destroy = true }
}

resource "azurerm_virtual_network" "lab" {
  count               = local.deploy ? 1 : 0
  name                = "vnet-winre-lab"
  location            = azurerm_resource_group.lab[0].location
  resource_group_name = azurerm_resource_group.lab[0].name
  address_space       = ["10.42.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "bastion" {
  count                = local.deploy ? 1 : 0
  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.lab[0].name
  virtual_network_name = azurerm_virtual_network.lab[0].name
  address_prefixes     = ["10.42.0.0/26"]
}

resource "azurerm_subnet" "vm" {
  count                = local.deploy ? 1 : 0
  name                 = "snet-vm"
  resource_group_name  = azurerm_resource_group.lab[0].name
  virtual_network_name = azurerm_virtual_network.lab[0].name
  address_prefixes     = ["10.42.1.0/24"]
}

resource "azurerm_subnet" "packer" {
  count                = local.deploy ? 1 : 0
  name                 = "snet-packer"
  resource_group_name  = azurerm_resource_group.lab[0].name
  virtual_network_name = azurerm_virtual_network.lab[0].name
  address_prefixes     = ["10.42.2.0/24"]
}

resource "azurerm_subnet" "runner" {
  count                = local.deploy ? 1 : 0
  name                 = "snet-runner"
  resource_group_name  = azurerm_resource_group.lab[0].name
  virtual_network_name = azurerm_virtual_network.lab[0].name
  address_prefixes     = ["10.42.3.0/24"]
}

resource "azurerm_network_security_group" "vm" {
  count               = local.deploy ? 1 : 0
  name                = "nsg-winre-vm"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  tags                = local.tags
}

resource "azurerm_network_security_rule" "vm_rdp_bastion" {
  count                       = local.deploy ? 1 : 0
  name                        = "Allow-RDP-from-Bastion"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "3389"
  source_address_prefix       = "10.42.0.0/26"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.vm[0].name
}

resource "azurerm_network_security_rule" "vm_deny_vnet" {
  count                       = local.deploy ? 1 : 0
  name                        = "Deny-lateral-VNet-inbound"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.vm[0].name
}

resource "azurerm_network_security_rule" "vm_allow_vnet_out" {
  count                       = local.deploy ? 1 : 0
  name                        = "Allow-VNet-outbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.vm[0].name
}

resource "azurerm_network_security_rule" "vm_allow_internet_out" {
  count                       = local.deploy && var.allow_internet_egress ? 1 : 0
  name                        = "Allow-Internet-egress-explicit"
  priority                    = 200
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.vm[0].name
}

resource "azurerm_network_security_rule" "vm_deny_internet_out" {
  count                       = local.deploy ? 1 : 0
  name                        = "Deny-Internet-egress"
  priority                    = 4096
  direction                   = "Outbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.vm[0].name
}

resource "azurerm_subnet_network_security_group_association" "vm" {
  count                     = local.deploy ? 1 : 0
  subnet_id                 = azurerm_subnet.vm[0].id
  network_security_group_id = azurerm_network_security_group.vm[0].id
}

resource "azurerm_network_security_group" "packer" {
  count               = local.deploy ? 1 : 0
  name                = "nsg-winre-packer"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  tags                = local.tags
}

resource "azurerm_network_security_rule" "packer_winrm_runner" {
  count                       = local.deploy ? 1 : 0
  name                        = "Allow-WinRM-HTTPS-from-runner"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "5986"
  source_address_prefix       = "10.42.3.0/24"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.packer[0].name
}

resource "azurerm_network_security_rule" "packer_deny_vnet" {
  count                       = local.deploy ? 1 : 0
  name                        = "Deny-lateral-VNet-inbound"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.packer[0].name
}

resource "azurerm_network_security_rule" "packer_allow_vnet_out" {
  count                       = local.deploy ? 1 : 0
  name                        = "Allow-VNet-outbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.packer[0].name
}

resource "azurerm_network_security_rule" "packer_deny_internet_out" {
  count                       = local.deploy ? 1 : 0
  name                        = "Deny-Internet-egress"
  priority                    = 4096
  direction                   = "Outbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.lab[0].name
  network_security_group_name = azurerm_network_security_group.packer[0].name
}

resource "azurerm_subnet_network_security_group_association" "packer" {
  count                     = local.deploy ? 1 : 0
  subnet_id                 = azurerm_subnet.packer[0].id
  network_security_group_id = azurerm_network_security_group.packer[0].id
}

resource "azurerm_public_ip" "bastion" {
  count               = local.deploy ? 1 : 0
  name                = "pip-winre-bastion"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_bastion_host" "lab" {
  count               = local.deploy ? 1 : 0
  name                = "bas-winre-lab"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  sku                 = var.bastion_sku
  virtual_network_id  = azurerm_virtual_network.lab[0].id
  tags                = local.tags

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = azurerm_subnet.bastion[0].id
    public_ip_address_id = azurerm_public_ip.bastion[0].id
  }
}

resource "azurerm_network_interface" "vm" {
  count               = local.deploy ? 1 : 0
  name                = "nic-winre-vm"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  tags                = local.tags

  ip_configuration {
    name                          = "private-ipconfig"
    subnet_id                     = azurerm_subnet.vm[0].id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "lab" {
  count               = local.deploy ? 1 : 0
  name                = "vm-winre-lab"
  computer_name       = "winrelab2022"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab[0].name
  size                = var.vm_size

  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.vm[0].id]

  source_image_id = var.custom_image_id != "" ? var.custom_image_id : null
  dynamic "source_image_reference" {
    for_each = var.custom_image_id == "" ? [1] : []
    content {
      publisher = "MicrosoftWindowsServer"
      offer     = "WindowsServer"
      sku       = "2022-datacenter-azure-edition"
      version   = "latest"
    }
  }

  os_disk {
    name                 = "os-winre-lab"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 128
  }

  boot_diagnostics {}
  identity {
    type = "SystemAssigned"
  }

  automatic_updates_enabled = true
  provision_vm_agent        = true
  secure_boot_enabled       = true
  vtpm_enabled              = true
  tags                      = local.tags

  lifecycle { prevent_destroy = true }
}

resource "azurerm_managed_disk" "evidence" {
  count                = local.deploy ? 1 : 0
  name                 = "disk-winre-evidence"
  location             = var.location
  resource_group_name  = azurerm_resource_group.lab[0].name
  storage_account_type = "StandardSSD_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.evidence_disk_size_gb
  tags                 = merge(local.tags, { Purpose = "Persistent-Reverse-Engineering-Evidence" })
  lifecycle { prevent_destroy = true }
}

resource "azurerm_virtual_machine_data_disk_attachment" "evidence" {
  count              = local.deploy ? 1 : 0
  managed_disk_id    = azurerm_managed_disk.evidence[0].id
  virtual_machine_id = azurerm_windows_virtual_machine.lab[0].id
  lun                = 0
  caching            = "ReadWrite"
}
