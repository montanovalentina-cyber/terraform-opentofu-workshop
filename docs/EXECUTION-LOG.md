# Resultados de la práctica

16 de diciembre de 2026 · [Configuración probada en Killercoda](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/tree/7df2ad8)

## Dos servidores en la misma máquina

En una sesión nueva de Ubuntu 24.04.5 LTS, `uname -m` devolvió `x86_64`. Tanto el cliente como el servidor de Docker estaban en la versión 29.1.3. Los puertos 18080 y 18081 estaban libres.

El instalador comprobó los dos ZIP con SHA-256. Después de `init` y `validate`, los dos planes propusieron crear una imagen y un contenedor. En la guía se destruye primero uno y después se crea el otro. En esta prueba quedaron activos al mismo tiempo para comparar las respuestas.

| Dato | Terraform 1.17.3 | OpenTofu 1.13.11 |
|---|---|---|
| Contenedor | `iac-terraform-web` | `iac-opentofu-web` |
| ID abreviado | `f80782321a89` | `7028db1d84d0` |
| Puerto en Ubuntu | 18080 | 18081 |
| Puerto en el contenedor | 80 | 80 |

Para ver el título y el código de respuesta de cada servidor se ejecutó este ciclo en Ubuntu.

```bash
for p in 18080 18081; do
  curl -fsS -w "Puerto $p HTTP %{http_code}\n" "http://127.0.0.1:$p" | grep -E 'title|HTTP'
done
```

Salida de la terminal de Killercoda

```text
<title>Welcome to nginx!</title>
Puerto 18080 HTTP 200
<title>Welcome to nginx!</title>
Puerto 18081 HTTP 200
```

En **Traffic / Ports**, Killercoda advierte que la vista externa requiere escuchar fuera de localhost. Como el taller usa `127.0.0.1`, la comprobación se hizo con curl dentro de la sesión.

`state list` mostró `docker_image.web` y `docker_container.web` en cada carpeta. El siguiente `plan` indicó que no había cambios. Tras cada `destroy` quedaron cero recursos en el estado. `docker ps -a --filter name=iac-` solo mostró los encabezados y curl devolvió el error 7 en ambos puertos. En ese momento el error era el resultado esperado.

## ¿Se puede cambiar el puerto sin recrear el contenedor?

Prueba aparte en macOS ARM64 con Docker Desktop, motor Linux 29.10.1 y proveedor `kreuzwerker/docker` 4.7.0. En cada carpeta `lab` se copió `terraform.tfvars.example` a `terraform.tfvars` después de crear el servidor.

| Herramienta | Puerto anterior → nuevo | ID anterior → nuevo |
|---|---|---|
| Terraform | 18080 → 18090 | `3dcfe4efdc40` → `c6c027d7fd25` |
| OpenTofu | 18081 → 18091 | `07478e1b8b41` → `ac148c95da6b` |

En ambos casos el resumen fue `Plan: 1 to add, 0 to change, 1 to destroy.` La dirección que llevaba la marca `-/+` era `docker_container.web`. El ID de la imagen, consultado con `docker inspect`, coincidió antes y después. La petición al puerto anterior falló y el nuevo devolvió HTTP 200. El siguiente plan salió sin cambios. Al terminar se destruyeron los recursos y se comprobó que los estados quedaron vacíos.

## Sin Docker

En Ubuntu 24.04.5 ARM64 se probaron las carpetas `local` desde un clon limpio. Al pasar de «Mi primer recurso» a «Segunda versión», `hashicorp/local` 2.9.1 reemplazó `generated/sitio/index.html`. La ruta se mantuvo y el ID cambió. Después de `destroy` no quedó el archivo. Los directorios vacíos se quitaron con `rmdir`.

## Dos problemas que aparecieron

- Al ejecutar los validadores desde una carpeta de laboratorio, Bash no encontró `scripts/`. La ruta parte de la raíz del repositorio. Volver con `cd "$RAIZ"` resolvió el problema.
- Al pasar de Linux a macOS, Terraform rechazó la suma de verificación del proveedor en caché. Se repitió `init` y se revisaron las sumas con `providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64` usando la CLI de cada carpeta. Después se repitió el despliegue.

También se probaron dos entradas inválidas. Las dos herramientas rechazaron `host_port=70000` y `directory=../otra` al planear. En [GitHub Actions](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49971844365) pasaron las cuatro combinaciones de herramienta y carpeta. Estas comprobaciones de CI no levantan servidores.
