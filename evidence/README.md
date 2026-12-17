# Cómo comprobar el resultado

En la [bitácora](../docs/EXECUTION-LOG.md) están los puertos, los ID de los contenedores y la respuesta de Nginx. Los ID cambian cada vez que se crea un contenedor.

Para repetir la comprobación en la terminal, guarda la URL que devuelve la herramienta antes de destruir el servicio. Este ejemplo corresponde a Terraform.

```bash
url=$(terraform output -raw url)
curl -sS -o /dev/null -w '%{http_code}\n' "$url"
```

Con Nginx activo debe aparecer `200`. Después de `terraform destroy`, vuelve a ejecutar la línea de curl con la misma variable. Si la conexión falla y `terraform state list` queda vacío, ya tienes dos comprobaciones de la limpieza. Con OpenTofu cambia `terraform` por `tofu`.

En [Actions](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions) se puede revisar el formato y la validación de cada carpeta. La respuesta HTTP se comprueba dentro de Ubuntu.
