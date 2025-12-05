variable "ubuntu_24_img_url" {
  description = "Path or URL to the Ubuntu image"
  default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}
variable "ssh_keys" {
  description = "List of authorized SSH public keys"
  type        = list(string)
  default = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIuu0MajRls+OsfzEY4fMixL6sYDOpAWvavFVNOQPCcd gallagher@Gallagher",
  ]
}
variable "root_password" {
  description = "Root password for VMs"
  type        = string
  default     = "123"
  sensitive   = true
}
variable "network_config" {
  description = "Configuration for the libvirt network"
  type = object({
    name       = string
    autostart  = bool
    mode       = string
    domain     = string
    addresses  = list(string)
    dns_hosts  = list(object({
      hostname = string
      ip       = string
    }))
  })
  default = {
    name      = "internal"
    autostart = true
    mode      = "none"
    domain    = "armon.ir"
    addresses = ["10.198.12.0/24"]
    dns_hosts = [
      { hostname = "bemula", ip = "85.85.85.85" },
      { hostname = "web1", ip = "10.198.12.10" },
      { hostname = "web2", ip = "10.198.12.11" },
      { hostname = "test", ip = "10.198.12.11" }
    ]
  }
}

variable "vms" {
  description = "Map of VM configurations"
  type = map(object({
    vm_hostname = string
    memory      = number #GB
    vcpu        = number
    disk        = number #GB
    networks    = list(object({
      network_name = string
      mac          = optional(string)
      bridge       = optional(string)
    }))
  }))
  default = {
    "vm1" = {
      vm_hostname = "vm1"
      memory      = 4
      vcpu        = 4
      disk        = 30
      networks = [
        { network_name = "internal" },
        { network_name = "default" }
      ]
    },
  }
}
