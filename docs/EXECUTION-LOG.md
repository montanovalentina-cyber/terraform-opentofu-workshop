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

## Reproducción en copias aisladas de 3d5b9f4

Esta serie corresponde a otra ejecución. Los identificadores de la sección de Killercoda y los de esta tabla pertenecen a instancias distintas. Se utilizaron los mismos archivos de configuración y los bloqueos versionados.

| CLI en macOS ARM64 con Docker Desktop | Contenedor inicial | Reemplazo | Respuesta |
|---|---|---|---|
| Terraform | `b7173eed6cab` en 18080 | `277e405bda86` en 18090 | 200 en la URL nueva, conexión rechazada en la anterior |
| OpenTofu | `38ca48c3721f` en 18081 | `c10ff7b7f0d3` en 18091 | 200 en la URL nueva, conexión rechazada en la anterior |

En ambas configuraciones se comprobó la igualdad del ID de imagen antes y después, el cambio de ID del contenedor, la ausencia de cambios en el plan siguiente y el estado vacío al terminar. La imagen en caché conservó el prefijo `894d1b515cd2`. Los [registros de terminal](../evidence/README.md) muestran la salida seleccionada y los comandos empleados.

En una comprobación adicional de Terraform, la ruta inexistente devolvió 404 y la raíz devolvió 200. La lectura de `terraform show -json` identificó el formato 1.0 y dos recursos. Con el archivo activo, `-var=host_port=18092` produjo un plan hacia 18092. Al retirar el argumento se volvió a proponer 18090. Ninguno de estos dos planes se aplicó. Se retiraron los dos recursos de la comprobación.

En Ubuntu 24.04.5 ARM64 se creó y modificó el HTML con las dos herramientas. Después de la edición manual, Terraform detectó una modificación externa y propuso una creación. La recuperación devolvió el mismo ID de contenido inicial, `f0b8fc8649e495cd6a20e9b0ce82d1f7d3892083`. El siguiente plan quedó sin cambios y el archivo se retiró.
