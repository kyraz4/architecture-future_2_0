# Выводы для clinic_core и kafka_node закомментированы, так как сами ВМ временно отключены
# в main.tf из-за лимитов пробного аккаунта на диски (20 ГБ HDD).

# output "clinic_core_internal_ip" {
#   description = "Internal IP of Clinic Core VM"
#   value       = yandex_compute_instance.clinic_core.network_interface[0].ip_address
# }

# output "kafka_node_internal_ip" {
#   description = "Internal IP of Kafka Node VM"
#   value       = yandex_compute_instance.kafka_node.network_interface[0].ip_address
# }

output "bi_portal_public_ip" {
  description = "Public IP of BI Portal VM"
  value       = yandex_compute_instance.bi_portal.network_interface[0].nat_ip_address
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway"
  value       = yandex_vpc_gateway.nat_gateway.id
}
