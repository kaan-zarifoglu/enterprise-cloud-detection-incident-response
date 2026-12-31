variable "tenant_id" {
  description = "Microsoft Entra tenant ID of the approved lab."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.tenant_id)) && var.tenant_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide a real tenant GUID."
  }
}

variable "corp_subscription_id" {
  description = "Subscription ID of the existing Corp workload spoke."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.corp_subscription_id)) && var.corp_subscription_id != "00000000-0000-0000-0000-000000000000"
    error_message = "Provide a real Corp subscription GUID."
  }
}

variable "client_subnet_cidr" {
  description = "Address prefix of the existing Corp workload subnet."
  type        = string
  default     = "10.20.1.0/24"
  nullable    = false

  validation {
    condition     = var.client_subnet_cidr == "10.20.1.0/24"
    error_message = "This stack targets the existing Corp workload subnet at 10.20.1.0/24."
  }
}

variable "client_host_number" {
  description = "Static IPv4 host offset in the workload subnet. Confirm the candidate with the network owner before deployment."
  type        = number
  default     = 20
  nullable    = false

  validation {
    condition     = var.client_host_number >= 4 && var.client_host_number <= 254 && floor(var.client_host_number) == var.client_host_number
    error_message = "Provide a whole Azure-usable host number between 4 and 254."
  }
}

variable "client_ssh_public_key" {
  description = "OpenSSH-format RSA public key for the temporary Bastion SSH session."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^ssh-rsa [A-Za-z0-9+/=]+( [^\r\n]+)?$", trimspace(var.client_ssh_public_key)))
    error_message = "Provide a single OpenSSH-format RSA public key."
  }
}

variable "client_egress" {
  description = "Network approval, confirmed Bastion source CIDR and private HTTPS proxy for the T-05 client. This input does not enable deployment."
  type = object({
    approval_reference      = string
    bastion_ssh_source_cidr = string
    https_proxy = object({
      scheme         = string
      fqdn           = string
      port           = number
      ipv4_addresses = set(string)
    })
  })
  default = null

  validation {
    condition     = var.client_egress == null ? true : try(trimspace(var.client_egress.approval_reference) != "", false)
    error_message = "Provide the network approval reference covering Bastion SSH and the private proxy."
  }

  validation {
    condition = var.client_egress == null ? true : try(
      can(cidrnetmask(var.client_egress.bastion_ssh_source_cidr)) &&
      tonumber(split("/", var.client_egress.bastion_ssh_source_cidr)[1]) > 0 &&
      var.client_egress.bastion_ssh_source_cidr == format(
        "%s/%d",
        cidrhost(var.client_egress.bastion_ssh_source_cidr, 0),
        tonumber(split("/", var.client_egress.bastion_ssh_source_cidr)[1])
      ),
      false
    )
    error_message = "Provide the approved canonical Bastion source IPv4 CIDR, narrower than 0.0.0.0/0."
  }

  validation {
    condition = var.client_egress == null ? true : try(
      contains(["http", "https"], var.client_egress.https_proxy.scheme) &&
      length(var.client_egress.https_proxy.fqdn) <= 253 &&
      can(regex("(?i)^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]([a-z0-9-]{0,61}[a-z0-9])?$", var.client_egress.https_proxy.fqdn)) &&
      var.client_egress.https_proxy.port >= 1 &&
      var.client_egress.https_proxy.port <= 65535 &&
      floor(var.client_egress.https_proxy.port) == var.client_egress.https_proxy.port,
      false
    )
    error_message = "Provide the approved proxy transport scheme (http or https), a DNS hostname without credentials, and a whole port number."
  }

  validation {
    condition = var.client_egress == null ? true : try(
      length(var.client_egress.https_proxy.ipv4_addresses) > 0 && alltrue([
        for address in var.client_egress.https_proxy.ipv4_addresses :
        can(cidrnetmask("${address}/32")) && cidrhost("${address}/32", 0) == address && !contains(["0.0.0.0", "255.255.255.255"], address)
      ]),
      false
    )
    error_message = "Provide one or more approved proxy listener IPv4 addresses without ports or CIDR suffixes."
  }
}
