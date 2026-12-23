# Agent-based OKD installation on KVM

Choose one example. Each row of the Terraform `nodes` map assigns one VM
to an SSH host. Edit the host, role, IP and MAC directly in that map.

| Example | kvm1 | kvm2 | kvm3 |
| --- | --- | --- | --- |
| [sno](sno/main.tf) | master0 | | |
| [ha-3-node](ha-3-node/main.tf) | master0 | master1 | master2 |
| [ha-6-node](ha-6-node/main.tf) | master0, worker0 | master1, worker1 | master2, worker2 |

## Prepare the environment

- Use Terraform, Python 3.9+ with PyYAML, OpenSSH, matching x86_64
  `openshift-install` and `oc` binaries, and `nmstatectl` on the build machine.
  Allow access to the release registry and provide a pull secret and SSH public key.
- Set the cluster name, base domain, IPv4 network, gateway and DNS in the example.
  Reserve the node IPs and MACs. The first master in VM name order is the
  rendezvous host. All VMs use the same bridged network.
- With `platform: none`, provide external DNS for nodes, `api`, `api-int` and
  `*.apps` under the cluster domain. Route TCP 6443 and 22623 to masters,
  and 80 and 443 to ingress nodes (workers when present, otherwise masters).
  For SNO these records point to the single VM.
- On each SSH destination provide KVM, system libvirt, the default storage
  pool, bridge `br0`, and `virt-install`. The SSH user needs permission to
  write the ISO under `/var/lib/libvirt/images` and create system domains.
  Allow 8 vCPUs, 32 GiB RAM and a fresh 120 GiB disk per VM.

## Build locally

From this directory, select one example and a new private output directory.
Terraform only computes outputs. Credentials are added during rendering
and stay out of Terraform state.

```sh
cd ha-6-node
terraform init
terraform validate
terraform apply
out="$HOME/ha-6-node-build"
python3 ../cluster.py "$out" render "$HOME/pull-secret.json" "$HOME/.ssh/id_ed25519.pub"
cat "$out/nodes.json"
python3 ../cluster.py "$out" image
```

Inspect the placement and YAML before building. The installer consumes
`install-config.yaml` and `agent-config.yaml`. Keep the whole directory
private, including the ISO and generated credentials. After changing placement,
apply again and render into a new directory. Distribution and startup read
the original placement snapshot in `nodes.json`.

## Deploy to dedicated hosts

These commands change remote machines. Use fresh VM names and ensure
`/var/lib/libvirt/images/agent.x86_64.iso` can be replaced on each target.
Run each step once, in order. Distribution copies the ISO once per distinct
host. Startup creates one domain per VM with its assigned MAC and boots
from the empty disk followed by the CD-ROM, so the installed disk takes
priority on reboot. Inspect existing domains before retrying a partial start.

```sh
python3 ../cluster.py "$out" distribute
python3 ../cluster.py "$out" start
openshift-install agent wait-for install-complete --dir "$out"
```
