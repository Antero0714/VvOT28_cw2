terraform {
  required_version = ">= 1.5"
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "0.250.0"
    }
  }
}

variable "zone" {
  type    = string
  default = "ru-central1-d"
}

locals {
  folder_id = "b1gb4g521cmqb6q1juiq"
  zone      = var.zone
  prefix    = "vvot28-cw02"
  domain    = "files.vvot28.itiscl.ru"
  pub-key   = "~/.ssh/vvot28.pub"
  dns_zone  = "ru-itiscl-vvot28"
}

provider "yandex" {
  folder_id = local.folder_id
  zone      = local.zone
}

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

data "yandex_dns_zone" "student" {
  name = local.dns_zone
}

resource "yandex_vpc_network" "net" {
  name = "${local.prefix}-net"
}

resource "yandex_vpc_subnet" "subnet" {
  name           = "${local.prefix}-subnet"
  zone           = local.zone
  network_id     = yandex_vpc_network.net.id
  v4_cidr_blocks = ["10.28.2.0/24"]
}

resource "yandex_vpc_security_group" "web" {
  name       = "${local.prefix}-sg"
  network_id = yandex_vpc_network.net.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "vm" {
  name        = "${local.prefix}-vm"
  zone        = local.zone
  platform_id = "standard-v3"

  resources {
    cores         = 4
    core_fraction = 100
    memory        = 8
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      name     = "${local.prefix}-disk"
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-ssd"
      size     = 20
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${trimspace(file(pathexpand(local.pub-key)))}"
  }
}

resource "yandex_dns_recordset" "files" {
  zone_id = data.yandex_dns_zone.student.id
  name    = "${local.domain}."
  type    = "A"
  ttl     = 600
  data    = [yandex_compute_instance.vm.network_interface[0].nat_ip_address]
}

output "vm_public_ip" {
  value = yandex_compute_instance.vm.network_interface[0].nat_ip_address
}

output "domain" {
  value = local.domain
}
