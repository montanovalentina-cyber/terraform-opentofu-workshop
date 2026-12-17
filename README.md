# Terraform y OpenTofu en Linux

Desarrollo de Software · Grupo DS2Z51 · Universidad del Valle, sede Zarzal

¿Qué pasa si Nginx ya está funcionando y cambiamos el puerto en el archivo de configuración? En esta práctica montamos el mismo servidor con Terraform y con OpenTofu para comparar lo que anuncia cada plan con lo que termina pasando en Docker.

**[Abrir el taller paso a paso](docs/workshop-guide.md)** · [Comandos](docs/commands.md) · [Resultados de las pruebas](docs/EXECUTION-LOG.md)

## Para empezar

Abre [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu). En la terminal necesitas Bash, Git, curl, unzip, sha256sum y conexión a internet. La sesión es temporal, así que conviene tener la guía abierta en otra pestaña.

```bash
git clone https://github.com/montanovalentina-cyber/terraform-opentofu-workshop.git
cd terraform-opentofu-workshop
```

Continúa en la sección 3 de la guía, donde se guarda la ruta del proyecto en `RAIZ`. Los scripts instalan Terraform 1.17.3 y OpenTofu 1.13.11 en la carpeta del usuario.

| Carpeta | Qué se puede comprobar |
|---|---|
| [terraform/lab](terraform/lab) | Nginx responde en `127.0.0.1:18080`. |
| [opentofu/lab](opentofu/lab) | El segundo contenedor escucha en `127.0.0.1:18081` y tiene su propio estado. |
| [terraform/local](terraform/local) y [opentofu/local](opentofu/local) | Si no hay acceso a Docker, se puede crear y modificar un archivo HTML en disco. |

## Qué cambió al mover el puerto

En la prueba con Terraform, el plan mostró esta línea al pasar de 18080 a 18090.

```text
~ external = 18080 -> 18090 # forces replacement
```

Aunque solo cambió un número, Docker terminó con otro contenedor. El nombre siguió siendo `iac-terraform-web` y la imagen fue la misma. La pista para distinguirlos fue el ID. El [ejercicio de cambio de puerto](docs/workshop-guide.md#10-qué-pasa-si-cambia-el-puerto) permite repetir la prueba.

Los dos servidores se probaron en Killercoda con Docker 29.1.3. El cambio de puerto se probó por separado con Docker Desktop. La [validación en GitHub Actions](.github/workflows/iac-validation.yml) revisa formato y configuración. Para saber si Nginx responde hay que hacer la petición desde Linux.
