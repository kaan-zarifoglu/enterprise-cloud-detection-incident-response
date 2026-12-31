variable "tenant_id" {
  description = "Microsoft Entra tenant ID for the lab subscriptions."
  type        = string
}

variable "connectivity_subscription_id" {
  description = "ID of the existing Connectivity subscription."
  type        = string
}

variable "corp_subscription_id" {
  description = "ID of the existing Corp subscription, used for read-only VNet discovery."
  type        = string
}

variable "proxy_ssh_public_key" {
  description = "OpenSSH RSA public key for Linux provisioning. The proxy NSG allows no inbound SSH."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^ssh-rsa [A-Za-z0-9+/=]+( [^\\r\\n]+)?$", trimspace(var.proxy_ssh_public_key)))
    error_message = "Provide an OpenSSH RSA public key."
  }
}

variable "approval_reference" {
  description = "Reference for the approved proxy IPAM, Hub NAT and exact client source. This input does not enable deployment."
  type        = string
  default     = ""
  nullable    = false
}
