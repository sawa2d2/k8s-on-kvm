module "cluster" {
  source      = "../cluster"
  name        = "ha-6-node"
  base_domain = "example.com"
  network     = "192.168.8.0/24"
  gateway     = "192.168.8.1"
  dns         = "192.168.8.1"

  nodes = {
    master0 = { host = "kvm1", role = "master", ip = "192.168.8.80", mac = "52:54:00:00:00:50" }
    master1 = { host = "kvm2", role = "master", ip = "192.168.8.81", mac = "52:54:00:00:00:51" }
    master2 = { host = "kvm3", role = "master", ip = "192.168.8.82", mac = "52:54:00:00:00:52" }
    worker0 = { host = "kvm1", role = "worker", ip = "192.168.8.83", mac = "52:54:00:00:00:53" }
    worker1 = { host = "kvm2", role = "worker", ip = "192.168.8.84", mac = "52:54:00:00:00:54" }
    worker2 = { host = "kvm3", role = "worker", ip = "192.168.8.85", mac = "52:54:00:00:00:55" }
  }
}

output "cluster" {
  value = module.cluster.config
}
