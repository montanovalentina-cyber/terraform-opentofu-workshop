output "url" {
  value = "http://127.0.0.1:${var.host_port}"
}
output "container_name" {
  value = docker_container.web.name
}
output "container_id" {
  value = docker_container.web.id
}
