packer {
  required_version = ">= 1.10.0, < 2.0.0"
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "= 1.8.0"
    }
  }
}
variable "region" {
  type    = string
  default = "us-east-2"
  validation {
    condition     = var.region == "us-east-2"
    error_message = "The project region is us-east-2."
  }
}
variable "source_ami" {
  type    = string
  default = "ami-00000000000000000"
}
variable "subnet_id" {
  type    = string
  default = "subnet-00000000000000000"
}
variable "security_group_id" {
  type    = string
  default = "sg-00000000000000000"
}
variable "build_approved" {
  type    = bool
  default = false
}
source "amazon-ebs" "windows2022" {
  region                      = var.region
  source_ami                  = var.build_approved ? var.source_ami : "ami-00000000000000000"
  instance_type               = "t3.large"
  ami_name                    = "peos-winre-windows2022-{{timestamp}}"
  subnet_id                   = var.subnet_id
  security_group_id           = var.security_group_id
  associate_public_ip_address = false
  ssh_interface               = "private_ip"
  communicator                = "winrm"
  winrm_username              = "Administrator"
  winrm_use_ssl               = true
  winrm_use_ntlm              = true
  winrm_insecure              = true
  winrm_timeout               = "30m"
  user_data_file              = "./bootstrap-winrm.ps1"
  encrypt_boot                = true
  imds_support                = "v2.0"

  tags = {
    Project = "PEOS-Windows-RE-Lab"
    Image   = "WindowsServer2022"
  }
}
build {
  sources = ["source.amazon-ebs.windows2022"]
  provisioner "powershell" {
    script = "../scripts/prepare-image.ps1"
  }
  provisioner "powershell" {
    script            = "../scripts/generalize-image.ps1"
    expect_disconnect = true
  }
  post-processor "manifest" {
    output     = "packer-manifest.json"
    strip_path = true
  }
}
