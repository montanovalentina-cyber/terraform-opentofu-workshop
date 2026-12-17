# Apuntes para la exposición

Tiempo estimado de 67 minutos. En Killercoda el contador arrancó en 60, así que la introducción se puede hacer con el repositorio abierto. La parte de Ubuntu va del minuto 7 al 56. Para el cierre basta con GitHub.

[Guía](workshop-guide.md) · [Comandos](commands.md) · [Preguntas de repaso](defensa.md)

## 00–07 · ¿Por qué aparecen dos recursos si solo hay una página?

Abrir el README y dibujar el recorrido de una petición desde Ubuntu hasta Nginx. Con `cat terraform/lab/main.tf` señalar la imagen y el contenedor. Dejar planteada la pregunta de qué pasaría al mover el puerto. Si GitHub tarda en cargar, usar la copia local.

## 07–13 · Preparar Ubuntu

Abrir Killercoda, mostrar `cat /etc/os-release` y seguir la instalación de la sección 3. En `docker version` buscar la parte del servidor. Explicar por qué la versión del cliente por sí sola no alcanza. Si el motor está inaccesible, seguir con `RUTA=local` y mostrar el HTML en disco.

## 13–21 · Leer el código antes de ejecutarlo

Entrar con `cd "$RAIZ/terraform/$RUTA"` y abrir `cat versions.tf providers.tf main.tf`. Seguir la referencia `docker_image.web.image_id` para explicar qué debe existir primero. Para la ruta local, ubicar dónde se forma el nombre del archivo. Si los archivos no coinciden, comprobar `pwd`.

## 21–29 · Seguir el valor de una variable

Mostrar `cat variables.tf outputs.tf terraform.tfvars.example`. Buscar dónde se declara el 18080, dónde se usa y dónde vuelve a aparecer como parte de una URL. Comparar con el 80 interno. Si aparece un valor distinto, buscar un `terraform.tfvars` activo. Con el ejemplo local se puede seguir el título hasta el HTML.

## 29–37 · Leer el primer plan

Ejecutar `terraform fmt -recursive`, `terraform init`, `terraform validate` y `terraform plan`. Buscar el proveedor descargado y contar los signos `+`. ¿Qué información falta hasta que Docker cree el contenedor? Ante un error de instalación, revisar la versión y el acceso al registro antes de continuar.

## 37–45 · Comprobar la página

Revisar `terraform apply` antes de confirmar. Con `terraform output` copiar la URL y hacer la petición con curl. Comparar `terraform state list` y `terraform show` con `docker ps`. Repetir `terraform plan` sin editar. Si curl falla, comprobar el puerto publicado. En la ruta local, abrir el archivo y cambiar el título.

## 45–49 · Retirar el servidor

Ejecutar `terraform destroy` y revisar `terraform state list`. Repetir la petición a la URL anterior. Explicar por qué esta vez se espera un error. Si hay respuesta, identificar el proceso con `ss -ltn`. Dejar claro qué pasó con la imagen antes de abrir la segunda carpeta.

## 49–56 · Comparar con OpenTofu

Seguir la sección 6 desde `tofu version` hasta `tofu destroy`. Mostrar la diferencia en los nombres, el puerto 18081 y el segundo estado. Si el ejecutable rechaza la versión, comprobar la carpeta y la CLI. Reservar tiempo para verificar la limpieza aunque se alargue este tramo.

## 56–63 · Revisar un cambio en GitHub

Abrir el historial de commits y [una ejecución de Actions](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49971844365). Comparar con `git log --oneline` y `cat .github/workflows/iac-validation.yml`. Buscar las dos herramientas y las dos carpetas. Si falla la conexión, señalar en el YAML qué comprueba cada paso y por qué falta la prueba HTTP.

## 63–67 · Volver a la pregunta inicial

Abrir la [comparación de los ID](EXECUTION-LOG.md) y explicar el reemplazo del contenedor. ¿Qué dato habría pasado desapercibido al mirar solo el nombre? Cerrar con `git status --short` en el clon y explicar por qué el estado se queda fuera del repositorio. Si hay cambios, revisar `git diff` antes de incluir nada.
