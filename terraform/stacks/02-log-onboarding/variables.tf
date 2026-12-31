variable "tenant_id" {
  description = "Microsoft Entra tenant ID of the authorised lab."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id)) && var.tenant_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide a real tenant GUID."
  }
}

variable "subscription_id" {
  description = "Subscription ID of the existing platform management subscription."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id)) && var.subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the existing management subscription GUID."
  }
}
variable "security_subscription_id" {
  description = "Subscription ID of the existing platform security subscription."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.security_subscription_id)) && var.security_subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the existing security subscription GUID."
  }
}

variable "soc_reader_group_object_id" {
  description = "Object ID of the existing Project 03 SOC Readers security group."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.soc_reader_group_object_id)) && var.soc_reader_group_object_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the object GUID of the existing SOC Readers group."
  }
}

variable "entra_workspace_resource_id" {
  description = "ARM resource ID of the existing Entra log workspace identified in T-19."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("(?i)^/subscriptions/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$", var.entra_workspace_resource_id))
    error_message = "Provide the full ARM resource ID of the Entra Log Analytics workspace."
  }
}

variable "corp_subscription_id" {
  description = "Subscription ID of the existing Corp workload spoke used for private lab validation."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.corp_subscription_id)) && var.corp_subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the existing Corp workload subscription GUID."
  }
}

variable "enable_key_vault_probe" {
  description = "Create the temporary private Key Vault test client and its two dedicated identities."
  type        = bool
  default     = false
  nullable    = false
}

variable "key_vault_probe_ssh_public_key" {
  description = "Existing RSA public key required by Azure for the temporary Linux VM."
  type        = string
  default     = null

  validation {
    condition     = !var.enable_key_vault_probe || can(regex("^ssh-rsa [A-Za-z0-9+/=]+$", trimspace(var.key_vault_probe_ssh_public_key)))
    error_message = "The enabled Key Vault probe needs an RSA SSH public key without a trailing comment."
  }
}
