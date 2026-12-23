variable "name" { type = string }
variable "base_domain" { type = string }
variable "network" { type = string }
variable "gateway" { type = string }
variable "dns" { type = string }

variable "nodes" {
  type = map(object({
    host = string
    role = string
    ip   = string
    mac  = string
  }))

  validation {
    condition     = alltrue([for node in var.nodes : contains(["master", "worker"], node.role)])
    error_message = "Each node must be a master or worker."
  }
}

locals {
  masters = [for node in var.nodes : node.ip if node.role == "master"]
  install = {
    apiVersion   = "v1"
    baseDomain   = var.base_domain
    metadata     = { name = var.name }
    controlPlane = { name = "master", replicas = length(local.masters) }
    compute      = [{ name = "worker", replicas = length(var.nodes) - length(local.masters) }]
    platform     = { none = {} }
    networking = {
      networkType    = "OVNKubernetes"
      machineNetwork = [{ cidr = var.network }]
      clusterNetwork = [{ cidr = "10.128.0.0/14", hostPrefix = 23 }]
      serviceNetwork = ["172.30.0.0/16"]
    }
  }

  agent = {
    apiVersion   = "v1beta1"
    kind         = "AgentConfig"
    metadata     = { name = var.name }
    rendezvousIP = local.masters[0]
    hosts = [for name, node in var.nodes : {
      hostname        = name
      role            = node.role
      interfaces      = [{ name = "ens3", macAddress = node.mac }]
      rootDeviceHints = { deviceName = "/dev/vda" }
      networkConfig = {
        interfaces = [{
          name        = "ens3"
          type        = "ethernet"
          state       = "up"
          mac-address = node.mac
          ipv4 = {
            enabled = true
            dhcp    = false
            address = [{ ip = node.ip, prefix-length = tonumber(split("/", var.network)[1]) }]
          }
        }]
        dns-resolver = { config = { server = [var.dns] } }
        routes = { config = [{
          destination        = "0.0.0.0/0"
          next-hop-address   = var.gateway
          next-hop-interface = "ens3"
          table-id           = 254
        }] }
      }
    }]
  }
}

output "config" {
  value = {
    nodes   = var.nodes
    install = local.install
    agent   = local.agent
  }
}
