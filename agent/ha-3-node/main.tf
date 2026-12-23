module "cluster" {
  source      = "../cluster"
  name        = "ha-3-node"
  base_domain = "example.com"
  network     = "192.168.8.0/24"
  gateway     = "192.168.8.1"
  dns         = "192.168.8.1"

  nodes = {
    master0 = { host = "kvm1", role = "master", ip = "192.168.8.80", mac = "52:54:00:00:00:50" }
    master1 = { host = "kvm2", role = "master", ip = "192.168.8.81", mac = "52:54:00:00:00:51" }
    master2 = { host = "kvm3", role = "master", ip = "192.168.8.82", mac = "52:54:00:00:00:52" }
  }
}

output "cluster" {
  value = module.cluster.config
}
