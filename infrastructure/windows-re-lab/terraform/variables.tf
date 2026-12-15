variable "subscription_id" {
  type        = string
  description = "Azure subscription GUID; alternatively ARM_SUBSCRIPTION_ID."
  default     = ""
  validation {
    condition     = var.subscription_id == "" || can(regex("^[0-9a-fA-F-]{36}$", var.subscription_id))
    error_message = "subscription_id deve ser um GUID ou vazio para usar variável de ambiente."
  }
}

variable "location" {
  type    = string
  default = "brazilsouth"
}

variable "provisioning_approved" {
  description = "Trava fail-closed; manter false até autorização humana."
  type        = bool
  default     = false
}

variable "provisioning_approval_phrase" {
  type    = string
  default = ""
  validation {
    condition     = !var.provisioning_approved || var.provisioning_approval_phrase == "I_AUTHORIZE_BILLABLE_AZURE_RESOURCES"
    error_message = "Provisionamento bloqueado: a frase só pode ser fornecida após autorização explícita."
  }
}

variable "admin_username" {
  type    = string
  default = "labadmin"
  validation {
    condition     = length(var.admin_username) >= 3 && length(var.admin_username) <= 20 && !contains(["administrator", "admin", "root"], lower(var.admin_username))
    error_message = "Use um usuário local de 3-20 caracteres diferente de Administrator/admin/root."
  }
}

variable "admin_password" {
  type        = string
  description = "Injetar por secret manager/TF_VAR_admin_password; nunca versionar."
  sensitive   = true
  nullable    = true
  default     = null
  validation {
    condition     = !var.provisioning_approved || try(length(var.admin_password) >= 20, false)
    error_message = "Com provisionamento aprovado, admin_password deve ter pelo menos 20 caracteres."
  }
}

variable "vm_size" {
  type    = string
  default = "Standard_D4s_v5"
}

variable "packer_vm_size" {
  type    = string
  default = "Standard_D2s_v5"
}

variable "bastion_sku" {
  type    = string
  default = "Basic"
  validation {
    condition     = contains(["Basic", "Standard"], var.bastion_sku)
    error_message = "bastion_sku deve ser Basic ou Standard."
  }
}

variable "allow_internet_egress" {
  type        = bool
  description = "Exceção de egress; false por padrão."
  default     = false
}

variable "evidence_disk_size_gb" {
  type    = number
  default = 128
  validation {
    condition     = var.evidence_disk_size_gb >= 32 && var.evidence_disk_size_gb <= 4096
    error_message = "O disco de evidências deve ter 32-4096 GB."
  }
}

variable "custom_image_id" {
  type        = string
  description = "ID de versão da Azure Compute Gallery compatível com Trusted Launch; vazio usa Marketplace."
  default     = ""
  validation {
    condition     = var.custom_image_id == "" || can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Compute/galleries/[^/]+/images/[^/]+/versions/[0-9]+[.][0-9]+[.][0-9]+$", var.custom_image_id))
    error_message = "Use o ID completo de uma versão numérica da Azure Compute Gallery, não uma Managed Image ou latest."
  }
}
