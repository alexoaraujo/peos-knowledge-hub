variable "region" {
  type    = string
  default = "sa-east-1"
}
variable "availability_zone" {
  type    = string
  default = "sa-east-1a"
}
variable "windows_ami" {
  description = "Explicit regional Amazon-owned Windows Server 2022 Full Base x86_64 AMI; verify owner, root size and availability before deployment."
  type        = string
  default     = "ami-00000000000000000"
}
variable "bastion_ami" {
  description = "Explicit regional Amazon Linux 2023 x86_64 AMI with a current SSM Agent."
  type        = string
  default     = "ami-00000000000000000"
}
variable "windows_public_key" {
  description = "RSA public key only; keep private key outside Git and CI."
  type        = string
  default     = ""
}
variable "windows_instance_type" {
  type    = string
  default = "t3.large"
}
variable "bastion_instance_type" {
  type    = string
  default = "t3.micro"
}
variable "windows_root_gib" {
  type    = number
  default = 64
  validation {
    condition     = var.windows_root_gib >= 30 && var.windows_root_gib <= 128
    error_message = "Review the source AMI snapshot minimum and approved cost."
  }
}
