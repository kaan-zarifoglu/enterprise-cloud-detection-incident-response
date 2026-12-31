variable "tenant_id" {
  description = "Microsoft Entra tenant ID of the approved lab."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id)) && var.tenant_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the nonzero tenant GUID."
  }
}

variable "subscription_id" {
  description = "Subscription ID of the existing Landing Zone security subscription that hosts the Sentinel workspace."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id)) && var.subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the nonzero security subscription GUID."
  }
}

variable "workspace_resource_group_name" {
  description = "Existing Landing Zone resource group that contains the security workspace."
  type        = string
  nullable    = false
  default     = "rg-alz-security-weu"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.()-]{1,90}$", var.workspace_resource_group_name)) && !endswith(var.workspace_resource_group_name, ".")
    error_message = "Provide a valid Azure resource group name that does not end in a period."
  }
}

variable "workspace_name" {
  description = "Existing Landing Zone Log Analytics workspace selected in ADR 0001."
  type        = string
  nullable    = false
  default     = "law-alz-security-weu"

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{2,61}[a-zA-Z0-9]$", var.workspace_name))
    error_message = "Provide a 4-63 character workspace name starting and ending with a letter or digit."
  }
}

variable "soc_pilot_user_object_id" {
  description = "Entra object ID of the approved Project 02 pilot user for the Sentinel Reader group."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.soc_pilot_user_object_id)) && var.soc_pilot_user_object_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the nonzero Entra object GUID of the approved pilot user."
  }
}
