# Esta carpeta tiene su propio estado y su propia selección de proveedor.
terraform {
  required_version = "= 1.13.11"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "= 4.7.0"
    }
  }
}
