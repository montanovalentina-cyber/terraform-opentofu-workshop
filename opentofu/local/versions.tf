# Esta carpeta tiene su propio estado y su propia selección de proveedor.
terraform {
  required_version = "= 1.13.11"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "= 2.9.1"
    }
  }
}
