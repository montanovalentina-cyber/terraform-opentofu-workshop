# Esta carpeta tiene su propio estado y su propia selección de proveedor.
terraform {
  required_version = "= 1.17.3"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "= 4.7.0"
    }
  }
}
