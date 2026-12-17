variable "image" {
  type    = string
  default = "nginx:1.30-alpine"
}
variable "container_name" {
  type    = string
  default = "iac-terraform-web"
}
variable "host_port" {
  type    = number
  default = 18080
  validation {
    condition     = var.host_port >= 1024 && var.host_port <= 65535 && floor(var.host_port) == var.host_port
    error_message = "Elige un puerto entero entre 1024 y 65535."
  }
}
