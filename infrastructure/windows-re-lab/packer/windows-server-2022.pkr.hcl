packer {
  required_version = ">= 1.16.0, < 2.0.0"
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "= 2.6.4"
    }
  }
}

variable "resource_group_name" {
  type    = string
  default = "rg-winre-lab"
}
variable "packer_build_resource_group_name" {
  type    = string
  default = "rg-winre-lab-packer"
}
variable "vnet_name" {
  type    = string
  default = "vnet-winre-lab"
}
variable "packer_subnet_name" {
  type    = string
  default = "snet-packer"
}

source "azure-arm" "windows_server_2022" {
  use_azure_cli_auth                 = true
  build_resource_group_name          = var.packer_build_resource_group_name
  managed_image_resource_group_name  = var.resource_group_name
  managed_image_name                 = "winre-lab-windows-server-2022"
  managed_image_storage_account_type = "Standard_LRS"

  os_type         = "Windows"
  image_publisher = "MicrosoftWindowsServer"
  image_offer     = "WindowsServer"
  image_sku       = "2022-datacenter-azure-edition"
  image_version   = "latest"
  vm_size         = "Standard_D2s_v5"

  virtual_network_name                   = var.vnet_name
  virtual_network_subnet_name            = var.packer_subnet_name
  virtual_network_resource_group_name    = var.resource_group_name
  private_virtual_network_with_public_ip = false

  communicator   = "winrm"
  winrm_use_ssl  = true
  winrm_insecure = true
  winrm_timeout  = "30m"

  azure_tags = {
    Project   = "PEOS-Knowledge-Hub"
    Workload  = "Windows-Reverse-Engineering-Lab"
    ManagedBy = "Packer"
  }
}

build {
  name    = "windows-re-lab"
  sources = ["source.azure-arm.windows_server_2022"]

  provisioner "powershell" {
    script           = "../scripts/prepare-image.ps1"
    environment_vars = ["BASTION_SUBNET_CIDR=10.42.0.0/26"]
  }

  provisioner "powershell" {
    script = "../scripts/generalize-image.ps1"
  }

  post-processor "manifest" {
    output     = "packer-manifest.json"
    strip_path = true
  }
}
