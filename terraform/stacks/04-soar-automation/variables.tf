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
  description = "Subscription ID of the existing Security workspace."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.security_subscription_id)) && var.security_subscription_id != var.subscription_id
    error_message = "Provide the existing Security subscription GUID separately from Management."
  }
}

variable "notification_adapter_uri" {
  description = "Approved HTTPS /notifications endpoint. Null keeps a reserved placeholder on the disabled workflow."
  type        = string
  default     = null

  validation {
    condition     = var.notification_adapter_uri == null ? true : can(regex("^https://[a-zA-Z0-9.-]+/notifications$", var.notification_adapter_uri))
    error_message = "Use an HTTPS hostname followed by /notifications."
  }
}

variable "host" {
  description = "Optional inputs for the private Management VNet and SOAR host. Quota and network access require review before deployment."
  type = object({
    vnet_address_space   = string
    vm_size              = string
    disk_controller_type = optional(string)
    zone                 = string
    image_version        = string
    ssh_public_key       = string
  })
  default = null

  validation {
    condition = var.host == null ? true : (
      can(cidrnetmask(var.host.vnet_address_space))
      && try(tonumber(split("/", var.host.vnet_address_space)[1]) <= 27, false)
      && contains(["1", "2", "3"], var.host.zone)
      && (var.host.disk_controller_type == null ? true : contains(["SCSI", "NVMe"], var.host.disk_controller_type))
      && length(trimspace(var.host.ssh_public_key)) > 0
      && length(trimspace(var.host.vm_size)) > 0
      && can(regex("^[0-9]+[.][0-9]+[.][0-9]+$", var.host.image_version))
    )
    error_message = "Provide an IPv4 VNet prefix of /27 or larger, zone, VM size, pinned Ubuntu version and SSH public key."
  }
}

variable "network_access" {
  description = "Optional Bastion and Firewall inputs. Provide the published West Europe Consumption Logic Apps outbound addresses."
  type = object({
    logic_app_outbound_cidrs = set(string)
    bastion_operator_cidrs   = set(string)
    soc_gateway_fqdn         = optional(string)
  })
  default = null

  validation {
    condition = var.network_access == null ? true : (
      var.host != null
      && try(tonumber(split("/", var.host.vnet_address_space)[1]) <= 24, false)
      && length(var.network_access.logic_app_outbound_cidrs) > 0
      && alltrue([for cidr in var.network_access.logic_app_outbound_cidrs : can(cidrnetmask(cidr)) && endswith(cidr, "/32")])
      && length(var.network_access.bastion_operator_cidrs) == 1
      && alltrue([for cidr in var.network_access.bastion_operator_cidrs : can(cidrnetmask(cidr)) && endswith(cidr, "/32")])
      && (var.network_access.soc_gateway_fqdn == null ? true : can(regex("^([a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?[.])+[a-zA-Z]{2,63}$", var.network_access.soc_gateway_fqdn)))
    )
    error_message = "Network access requires a host VNet of /24 or larger, West Europe outbound IPv4 /32 prefixes, exactly one operator IPv4 /32, and a valid optional SOC hostname."
  }
}
