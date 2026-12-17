variable "directory" {
  type    = string
  default = "sitio"
  validation {
    condition     = can(regex("^[a-z0-9_-]+$", var.directory))
    error_message = "Usa solo minúsculas ASCII, números, guion o guion bajo."
  }
}
variable "title" {
  type    = string
  default = "Mi primer recurso"
  validation {
    condition     = length(trimspace(var.title)) > 0 && !can(regex("[<>&]", var.title))
    error_message = "Escribe texto simple sin etiquetas ni entidades HTML."
  }
}
