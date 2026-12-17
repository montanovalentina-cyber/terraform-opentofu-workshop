# El proveedor crea los directorios padre que falten.
resource "local_file" "page" {
  filename             = "${path.module}/generated/${var.directory}/index.html"
  content              = "<!doctype html><html lang='es'><meta charset='utf-8'><title>${var.title}</title><h1>${var.title}</h1></html>\n"
  file_permission      = "0644"
  directory_permission = "0755"
}
