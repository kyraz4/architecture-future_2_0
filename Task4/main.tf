terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.100.0"
    }
  }
  required_version = ">= 1.0.0"
}

# Провайдер автоматически подхватит YC_TOKEN, YC_CLOUD_ID, YC_FOLDER_ID из окружения
provider "yandex" {
  zone = "ru-central1-a"
}

# Динамический поиск образа Ubuntu
data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2204-lts"
}

# --- СЕТЬ (VPC) ---
resource "yandex_vpc_network" "future_net" {
  name = "future-2-0-network"
}

# Публичная подсеть (для аналитики и BI)
resource "yandex_vpc_subnet" "public_subnet" {
  name           = "public-subnet"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.future_net.id
  v4_cidr_blocks = ["10.0.1.0/24"]
}

# Приватная подсеть (для медицины и финтеха)
resource "yandex_vpc_subnet" "private_subnet" {
  name           = "private-subnet"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.future_net.id
  v4_cidr_blocks = ["10.0.2.0/24"]
  route_table_id = yandex_vpc_route_table.nat_route.id
}

# NAT-шлюз и таблица маршрутизации
resource "yandex_vpc_gateway" "nat_gateway" {
  name = "nat-gateway"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "nat_route" {
  name       = "nat-route-table"
  network_id = yandex_vpc_network.future_net.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gateway.id
  }
}

# Группы безопасности
resource "yandex_vpc_security_group" "private_sg" {
  name       = "private-sg"
  network_id = yandex_vpc_network.future_net.id

  ingress {
    protocol       = "TCP"
    description    = "SSH from internal network"
    v4_cidr_blocks = ["10.0.0.0/8"]
    port           = 22
  }
  egress {
    protocol       = "ANY"
    description    = "Allow all outgoing"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "public_sg" {
  name       = "public-sg"
  network_id = yandex_vpc_network.future_net.id

  ingress {
    protocol       = "TCP"
    description    = "HTTPS for BI Portal"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 443
  }
  ingress {
    protocol       = "TCP"
    description    = "HTTP for BI Portal"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }
  egress {
    protocol       = "ANY"
    description    = "Allow all outgoing"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- ВЫЧИСЛИТЕЛЬНЫЕ РЕСУРСЫ ---

# ВМ 1 и ВМ 2 закомментированы из-за лимитов квоты (20 ГБ на HDD диски в пробном периоде)

# resource "yandex_compute_instance" "clinic_core" {
#   name        = "clinic-core-vm"
#   platform_id = "standard-v3"
#   zone        = "ru-central1-a"
#
#   resources {
#     cores  = 2
#     memory = 2
#   }
#
#   boot_disk {
#     initialize_params {
#       image_id = data.yandex_compute_image.ubuntu.id
#       size     = 8
#       type     = "network-hdd"
#     }
#   }
#
#   network_interface {
#     subnet_id          = yandex_vpc_subnet.private_subnet.id
#     security_group_ids = [yandex_vpc_security_group.private_sg.id]
#     nat                = false
#   }
#
#   metadata = {
#     ssh-keys = "ubuntu:${file("~/.ssh/id_rsa.pub")}"
#   }
# }

# resource "yandex_compute_instance" "kafka_node" {
#   name        = "kafka-node-vm"
#   platform_id = "standard-v3"
#   zone        = "ru-central1-a"
#
#   resources {
#     cores  = 2
#     memory = 2
#   }
#
#   boot_disk {
#     initialize_params {
#       image_id = data.yandex_compute_image.ubuntu.id
#       size     = 8
#       type     = "network-hdd"
#     }
#   }
#
#   network_interface {
#     subnet_id          = yandex_vpc_subnet.private_subnet.id
#     security_group_ids = [yandex_vpc_security_group.private_sg.id]
#     nat                = false
#   }
#
#   metadata = {
#     ssh-keys = "ubuntu:${file("~/.ssh/id_rsa.pub")}"
#   }
# }

# ВМ 3: BI Portal (Публичная) - ОСТАВЛЕНА ДЛЯ ТЕСТА
resource "yandex_compute_instance" "bi_portal" {
  name        = "bi-portal-vm"
  platform_id = "standard-v3"
  zone        = "ru-central1-a"

  resources {
    cores  = 2
    memory = 4
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 10       # Укладываемся в лимит 20 ГБ HDD
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public_subnet.id
    security_group_ids = [yandex_vpc_security_group.public_sg.id]
    nat                = true
  }

  metadata = {
    ssh-keys = "ubuntu:${file("~/.ssh/id_rsa.pub")}"
  }
}
