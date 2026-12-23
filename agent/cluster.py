#!/usr/bin/env python3
import argparse
import json
import shlex
import subprocess
from pathlib import Path

import yaml

ISO = "agent.x86_64.iso"
REMOTE_ISO = f"/var/lib/libvirt/images/{ISO}"


def distribute(directory, nodes):
    for host in sorted({node["host"] for node in nodes.values()}):
        subprocess.run(
            ["scp", "--", directory / ISO, f"{host}:{REMOTE_ISO}"], check=True
        )


def start(nodes):
    for name, node in nodes.items():
        command = [
            "virt-install",
            "--connect",
            "qemu:///system",
            "--name",
            name,
            "--memory",
            "32768",
            "--vcpus",
            "8",
            "--cpu",
            "host-passthrough",
            "--osinfo",
            "generic",
            "--disk",
            "size=120,bus=virtio,format=qcow2",
            "--disk",
            f"path={REMOTE_ISO},device=cdrom",
            "--import",
            "--boot",
            "hd,cdrom",
            "--network",
            f"bridge=br0,model=virtio,mac={node['mac']}",
            "--autostart",
            "--noautoconsole",
        ]
        subprocess.run(["ssh", "--", node["host"], shlex.join(command)], check=True)


def render(directory, secret, key):
    config = json.loads(
        subprocess.check_output(["terraform", "output", "-json", "cluster"])
    )
    install = config["install"]
    install["pullSecret"] = secret.read_text().strip()
    install["sshKey"] = key.read_text().strip()
    directory.mkdir(mode=0o700)
    (directory / "install-config.yaml").write_text(yaml.safe_dump(install))
    (directory / "agent-config.yaml").write_text(yaml.safe_dump(config["agent"]))
    (directory / "nodes.json").write_text(json.dumps(config["nodes"], indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    commands = parser.add_subparsers(dest="action", required=True)
    inputs = commands.add_parser("render")
    inputs.add_argument("secret", type=Path)
    inputs.add_argument("key", type=Path)
    commands.add_parser("image")
    commands.add_parser("distribute")
    commands.add_parser("start")
    args = parser.parse_args()
    directory = args.directory
    if args.action == "render":
        render(directory, args.secret, args.key)
    elif args.action == "image":
        subprocess.run(
            ["openshift-install", "agent", "create", "image", "--dir", directory],
            check=True,
        )
    else:
        nodes = json.loads((directory / "nodes.json").read_text())
        if args.action == "distribute":
            distribute(directory, nodes)
        else:
            start(nodes)


if __name__ == "__main__":
    main()
