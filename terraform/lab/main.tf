# Mantener la imagen en caché evita borrar una copia compartida.
resource "docker_image" "web" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "web" {
  name  = var.container_name
  image = docker_image.web.image_id

  # El servicio solo escucha en el equipo que ejecuta Docker.
  ports {
    internal = 80
    external = var.host_port
    ip       = "127.0.0.1"
  }
}
