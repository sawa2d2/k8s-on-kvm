module "cluster" {
  source      = "../cluster"
  name        = "sno"
  base_domain = "example.com"
  network     = "192.168.8.0/24"
  gateway     = "192.168.8.1"
  dns         = "192.168.8.1"

  nodes = {
    master0 = { host = "kvm1", role = "master", ip = "192.168.8.80", mac = "52:54:00:00:00:50" }
  }
}

output "cluster" {
  value = module.cluster.config
}
