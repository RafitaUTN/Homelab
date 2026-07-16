# -*- mode: ruby -*-
# vi: set ft=ruby :

VAGRANTFILE_API_VERSION = "2"

Vagrant.configure(VAGRANTFILE_API_VERSION) do |config|
  config.vm.box = "bento/ubuntu-24.04"
  config.vm.box_version = "202510.26.0"
  config.vm.hostname = "homelab"
  config.vm.boot_timeout = 600

  # ------------------------------------------------------------------
  # Provider: VirtualBox
  # ------------------------------------------------------------------
  config.vm.provider "virtualbox" do |vb|
    vb.name = "homelab-ubuntu"
    vb.cpus = 2
    vb.memory = 4096

    # Additional 30 GB disk (base box is ~10 GB, total = 40 GB)
    disk_file = "./.vagrant/homelab-disk.vmdk"
    unless File.exist?(disk_file)
      vb.customize [
        "createmedium", "disk",
        "--filename", disk_file,
        "--size", 30 * 1024,
        "--format", "VMDK"
      ]
    end
    vb.customize [
      "storageattach", :id,
      "--storagectl", "SATA Controller",
      "--port", 1,
      "--device", 0,
      "--type", "hdd",
      "--medium", disk_file
    ]

    vb.customize ["modifyvm", :id, "--ioapic", "on"]
    vb.customize ["modifyvm", :id, "--paravirtprovider", "kvm"]
    vb.customize ["modifyvm", :id, "--nestedpaging", "on"]
    vb.customize ["modifyvm", :id, "--largepages", "on"]
    vb.customize ["modifyvm", :id, "--vtxvpid", "on"]
    vb.customize ["modifyvm", :id, "--natdnsproxy1", "on"]
    vb.customize ["modifyvm", :id, "--natdnshostresolver1", "on"]
  end

  # ------------------------------------------------------------------
  # Network
  # ------------------------------------------------------------------
  # Adapter 1: NAT - internet access via host
  # Adapter 2: Bridged - LAN access at 192.168.10.100
  # Auto-detect the first real physical interface (skip Host-Only, Hyper-V, VPN)
  bridge_iface = `VBoxManage list bridgedifs`.scan(/^Name:\s+(.+)$/).flatten.find do |name|
    !name.match?(/Host-Only|vEthernet|Tailscale|VirtualBox|Loopback|Bluetooth/i)
  end
  config.vm.network "public_network",
    bridge: bridge_iface || "Wi-Fi",
    ip: "192.168.10.100",
    netmask: "255.255.255.0",
    gateway: "192.168.10.1",
    auto_config: false

  # ------------------------------------------------------------------
  # SSH
  # ------------------------------------------------------------------
  config.ssh.insert_key = true
  config.ssh.forward_agent = true

  # ------------------------------------------------------------------
  # Provisioning
  # ------------------------------------------------------------------
  config.vm.provision "shell",
    name: "01-system",
    path: "scripts/01-system.sh",
    privileged: true

  config.vm.provision "shell",
    name: "02-network",
    path: "scripts/02-network.sh",
    privileged: true

  config.vm.provision "shell",
    name: "03-security",
    path: "scripts/03-security.sh",
    privileged: true

  config.vm.provision "shell",
    name: "04-docker",
    path: "scripts/04-docker.sh",
    privileged: true

  config.vm.provision "shell",
    name: "05-services",
    path: "scripts/05-services.sh",
    privileged: false,
    env: {
      "HOST_IP" => "192.168.10.100"
    }

  config.vm.provision "shell",
    name: "06-verify",
    path: "scripts/06-verify.sh",
    privileged: true
end
