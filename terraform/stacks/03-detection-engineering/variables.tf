variable "tenant_id" {
  description = "Microsoft Entra tenant ID of the authorised lab."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id)) && var.tenant_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide a real tenant GUID."
  }
}

variable "security_subscription_id" {
  description = "Subscription ID of the existing Security workspace."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.security_subscription_id)) && var.security_subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide the existing Security subscription GUID."
  }
}
