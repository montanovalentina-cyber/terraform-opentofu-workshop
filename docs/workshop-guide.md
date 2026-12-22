# Taller de Terraform y OpenTofu en Linux

**Desarrollo de Software · DS2Z51 · Universidad del Valle, sede Zarzal**

Al cambiar el puerto de Nginx de 18080 a 18090, Docker sigue mostrando el nombre `iac-terraform-web`. ¿Sigue siendo el mismo contenedor? Para averiguarlo vamos a comparar el plan de Terraform con los identificadores que registra Docker y con la respuesta HTTP de los dos puertos.

El procedimiento parte de Ubuntu, despliega Nginx con Terraform y modifica una variable. Después se levanta el mismo servicio con OpenTofu en el puerto 18081. La última parte relaciona los resultados de la terminal con las validaciones que ejecuta GitHub Actions al recibir un cambio.

[Configuración de Terraform](#3-configuración-de-terraform) · [Primer despliegue](#5-despliegue-de-nginx) · [Cambio de puerto](#6-cambio-del-puerto-18080-al-18090) · [OpenTofu](#7-despliegue-con-opentofu) · [Git y GitHub Actions](#8-git-y-github-actions) · [Resultados de las pruebas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md)

## 1. Infraestructura como código

Con Docker podríamos escribir una orden para descargar una imagen y otra para arrancar el contenedor. Esa es una forma **imperativa** de trabajar. En este taller usamos una configuración **declarativa**. Escribimos qué debe existir y dejamos que la herramienta calcule los pasos. Guardar esa descripción en archivos que se pueden revisar y volver a ejecutar es la idea de *infraestructura como código* (IaC).

Este fragmento de [main.tf](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/terraform/lab/main.tf) conecta dos recursos.

```hcl
resource "docker_container" "web" {
  name  = var.container_name
  image = docker_image.web.image_id

  ports {
    internal = 80
    external = var.host_port
    ip       = "127.0.0.1"
  }
}
```

Nginx escucha en el puerto 80 dentro del contenedor. Desde Ubuntu hacemos la petición a otro puerto, por ejemplo el 18080. Docker se encarga de llevarla al 80.

```text
curl en Ubuntu → 127.0.0.1:18080 → puerto 80 del contenedor → Nginx
```

- `docker_container.web` es la dirección de un **recurso**. El nombre que vemos en `docker ps` sale de la **variable** `var.container_name`.
- `docker_image.web.image_id` se lee de otro recurso. Así queda indicada la dependencia entre la imagen y el contenedor.
- El **proveedor** de Docker es el complemento que consulta el motor y ejecuta los cambios. Un **output** devuelve un dato que nos interesa, por ejemplo la URL.
- El **estado** guarda la relación entre la dirección del recurso y el ID que Docker le asignó. Dos contenedores pueden tener el mismo nombre en momentos distintos. Por eso vamos a mirar también el ID.

Terraform es una herramienta de HashiCorp. OpenTofu nació como una bifurcación de Terraform y es un proyecto de código abierto bajo la Linux Foundation. Comparten la sintaxis HCL del ejemplo y muchos proveedores. Cada proyecto tiene sus propias versiones. En esta práctica cada uno trabaja con su propia carpeta y su propio estado.

### Configuración, estado y recursos en ejecución

| Fuente | Pregunta | Ejemplo |
|---|---|---|
| Archivos HCL y variables | ¿Qué se quiere tener? | Un contenedor con un puerto publicado |
| Estado local | ¿Qué objeto se vinculó con esta dirección? | `docker_container.web` está asociado con un ID concreto |
| Sistema en ejecución | ¿Qué existe y qué funciona ahora? | Docker enumera el contenedor y curl obtiene una página |

Durante el plan normal, la herramienta consulta al proveedor para actualizar su visión de los recursos que administra y calcula la diferencia con la configuración. La aplicación ejecuta operaciones y guarda el resultado en el estado. Un plan es una propuesta en un momento determinado. Si otro proceso ocupa el puerto después del plan, la aplicación todavía puede fallar.

```text
        archivos .tf + valores de entrada
                      |
                      v
estado previo -> comparar <- proveedor consulta Docker
                      |
                     plan
                      |
                revisar y aprobar
                      |
                    apply -> registrar el estado
                      |
            curl + docker ps + nuevo plan
```

Si se elimina un contenedor directamente desde Docker, el archivo `main.tf` sigue pidiendo que exista. El proveedor puede detectar su ausencia en el siguiente plan y proponer que se vuelva a crear. Esa diferencia entre la configuración y los recursos reales se conoce como *deriva*. En el anexo se reproduce el caso modificando un archivo HTML.

### Docker, HTTP y el significado de localhost

Una imagen puede usarse para iniciar varios contenedores. Cada uno tiene su propio entorno de ejecución y su identidad. Dos instancias de Nginx pueden escuchar en su respectivo puerto 80. El conflicto aparecería al intentar publicar las dos en la misma combinación de dirección y puerto del anfitrión.

```text
Ubuntu 127.0.0.1:18080  →  iac-terraform-web:80  →  página de Nginx
Ubuntu 127.0.0.1:18081  →  iac-opentofu-web:80   →  página de Nginx
```

En `http://127.0.0.1:18080/`, el protocolo es HTTP, la dirección apunta a la propia máquina, el número indica el puerto y la barra final solicita la raíz del sitio. Un código 200 indica que el servidor atendió esa petición correctamente. Un 404 implica que hubo respuesta HTTP pero la ruta solicitada no se encontró. Si curl no consigue abrir la conexión, todavía no hay una respuesta HTTP que interpretar.

En Killercoda, `127.0.0.1` corresponde a la máquina de Ubuntu cuando ejecutamos `curl` en su terminal. Esa misma dirección en el navegador del portátil apunta al portátil. Por eso las consultas se realizan dentro de Ubuntu.

## 2. Preparación en Linux

La práctica utiliza [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu) o una máquina de pruebas con Bash, Docker y acceso a GitHub, a los registros de proveedores y a Docker Hub. Mantén abierta la misma terminal durante el procedimiento. Ejecuta las órdenes línea por línea, especialmente cuando `apply` o `destroy` pidan confirmación.

### Revisar el sistema y el motor de Docker

```bash
cat /etc/os-release
uname -m
id -u
```

`PRETTY_NAME` identifica la distribución. El instalador admite `x86_64` y `aarch64`. Un resultado de `0` en `id -u` indica que la sesión corresponde al usuario raíz.

```bash
docker version
docker info --format '{{.OSType}} {{.ServerVersion}}'
command -v git curl unzip sha256sum
docker ps -a
ss -ltn
```

En `docker version` deben aparecer las secciones `Client` y `Server`. La primera confirma que existe el cliente. La segunda indica que pudo comunicarse con el motor que va a crear el contenedor. Si falla la conexión, consulta el [diagnóstico de Docker](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) o utiliza la [variante local con archivos HTML](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/commands.md).

`command -v` debe devolver cuatro rutas. En Ubuntu con UID 0, si faltan utilidades, se pueden instalar así.

```bash
apt-get update
apt-get install -y git curl unzip ca-certificates coreutils iproute2
```

Revisa la columna `NAMES` de `docker ps -a`, que incluye contenedores detenidos, y los puertos en escucha de `ss -ltn`. Se necesitan libres los nombres `iac-terraform-web` e `iac-opentofu-web` y los puertos 18080, 18090 y 18081. Si están ocupados, usa una sesión limpia para evitar intervenir otro servicio.

### Descargar el repositorio e instalar las dos herramientas

Desde una carpeta que aún no contenga el proyecto, ejecuta lo siguiente.

```bash
git clone https://github.com/montanovalentina-cyber/terraform-opentofu-workshop.git
cd terraform-opentofu-workshop
RAIZ=$PWD
pwd
ls -a
```

`RAIZ` conserva la ruta absoluta del clon. Desde allí se puede volver a cualquier carpeta aunque cambie el directorio de trabajo. Si ya estás en la raíz de un clon limpio, comienza en `RAIZ=$PWD`.

```bash
cat scripts/install-linux.sh
bash scripts/install-linux.sh
```

El [instalador](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/scripts/install-linux.sh) selecciona la arquitectura, descarga los dos ZIP y contrasta sus sumas SHA-256 antes de extraerlos. Si una suma falla, detén la instalación. Los ejecutables quedan en el directorio personal del usuario.

```bash
export PATH="$HOME/.local/taller-iac/bin:$PATH"
bash scripts/check-prerequisites.sh
RUTA=lab
```

`export` da prioridad a esos ejecutables en la terminal actual. El diagnóstico debe identificar Terraform 1.17.3 y OpenTofu 1.13.11. `RUTA=lab` selecciona las configuraciones de Docker.

## 3. Configuración de Terraform

```bash
cd "$RAIZ/terraform/$RUTA"
pwd
ls -a
```

Cada carpeta es una configuración completa. La herramienta lee juntos los archivos `.tf` del directorio actual.

| Archivo | Qué buscar |
|---|---|
| `versions.tf` | `required_version` fija la CLI y `required_providers` indica origen y versión del complemento. El bloque se llama `terraform` también en OpenTofu. |
| `providers.tf` | El bloque vacío usa la configuración predeterminada del proveedor. |
| `variables.tf` | Tipo, valor inicial y validación. El puerto debe ser entero entre 1024 y 65535. El directorio local solo admite un componente de ruta. |
| `main.tf` | Docker 4.7.0 obtiene `nginx:1.30-alpine`. Al leer `docker_image.web.image_id`, el contenedor depende de la imagen. Su puerto 80 se publica en loopback. Local 2.9.1 crea el HTML y sus carpetas padre bajo `generated`. |
| `outputs.tf` | Expone nombre, ID y URL o la ruta y el identificador del archivo. |
| `terraform.tfvars.example` | Ejemplo inactivo hasta copiarlo. Los valores reales quedan fuera de Git. |
| `.terraform.lock.hcl` | Selección y sumas de proveedores. Cada carpeta conserva su propio bloqueo versionado. |

### Del proveedor a la imagen

```bash
cat versions.tf
cat providers.tf
cat main.tf
```

En `versions.tf`, `required_version` restringe la versión del programa que interpreta los archivos. En cambio, `source = "kreuzwerker/docker"` y `version = "= 4.7.0"` identifican el complemento que habla con Docker. El bloque `provider "docker" {}` utiliza su configuración predeterminada.

El primer recurso de `main.tf` tiene esta estructura.

```hcl
resource "docker_image" "web" {
  name         = var.image
  keep_locally = true
}
```

`var.image` contiene la etiqueta `nginx:1.30-alpine`. Cuando el segundo recurso usa `image = docker_image.web.image_id`, Terraform necesita conocer el ID de la imagen antes de crear el contenedor. La dependencia se establece mediante esa referencia. Cambiar el orden de los bloques en el archivo no invierte la dependencia.

`keep_locally = true` permite conservar la imagen en la caché después de retirar el recurso del estado. Esto se comprueba al finalizar el despliegue.

```bash
docker ps -a --filter name=iac-
```

En un entorno limpio solo aparecen los encabezados. Ahora podemos distinguir cualquier contenedor previo de los que se creen durante la práctica.

### Seguir el nombre y el puerto desde la entrada hasta la URL

```bash
cat variables.tf
grep -n 'container_name' variables.tf main.tf
grep -n 'host_port' variables.tf main.tf outputs.tf
```

`grep -n` imprime las líneas que contienen cada nombre y su número dentro del archivo. El recorrido de `host_port` permite localizar los dos lugares que cambiarían al publicar otro puerto.

| Archivo | Expresión | Resultado inicial |
|---|---|---|
| `variables.tf` | `default = 18080` | Valor utilizado si no se especifica otro |
| `main.tf` | `external = var.host_port` | Docker publica el 18080 en Ubuntu |
| `outputs.tf` | `"http://127.0.0.1:${var.host_port}"` | La salida `url` devuelve `http://127.0.0.1:18080` |

```bash
cat variables.tf
```

La condición de `validation` combina tres comprobaciones con `&&`. El puerto debe ser mayor o igual que 1024, menor o igual que 65535 y coincidir con su parte entera. Así se rechazan tanto `70000` como `18080.5`. El tipo `number` por sí solo admitiría ambos valores.

```bash
cat terraform.tfvars.example
ls -a
cat outputs.tf
```

El ejemplo contiene el valor 18090. Su extensión `.example` impide que Terraform lo cargue automáticamente. Para el primer despliegue comprueba que aún no existe `terraform.tfvars`. En `outputs.tf` la URL se construye con la variable, mientras que el nombre y el identificador se obtienen de `docker_container.web`. Poder construir la URL antes del despliegue explica por qué hay que hacer una petición para comprobar el servicio.

```bash
cat "$RAIZ/.gitignore"
git ls-files
```

`git ls-files` lista los archivos que Git sigue en esta carpeta. Entre ellos aparecen el ejemplo de variables y `.terraform.lock.hcl`. Las reglas de `.gitignore` excluyen los valores de trabajo, las descargas de `.terraform/` y los estados locales.

## 4. Inicialización y primer plan

### Formato, instalación del proveedor y validación

```bash
terraform version
terraform fmt -recursive
terraform fmt -check -recursive
git diff
```

`fmt` normaliza el formato de HCL. Con `-check` se comprueba el formato sin escribir cambios. `git diff` permite ver exactamente qué modificó el primer comando. Si la copia ya estaba formateada, la comparación queda vacía.

```bash
terraform init
ls -a
head -n 8 .terraform.lock.hcl
```

`init` prepara el directorio de trabajo y descarga el proveedor. En `.terraform/` quedan los archivos de instalación. En `.terraform.lock.hcl` se registra la versión seleccionada y las sumas que permiten verificar futuras descargas. Comprueba que la entrada de Docker corresponde a la versión 4.7.0.

```bash
terraform validate
docker ps --filter name=iac-
```

`Success! The configuration is valid.` indica que la configuración pasó las comprobaciones de Terraform. En este punto todavía no se ha creado Nginx.

### Probar un valor fuera del intervalo

```bash
terraform plan -var=host_port=70000
git diff -- variables.tf
```

La primera línea debe fallar con el mensaje `Elige un puerto entero entre 1024 y 65535.` La opción `-var` solo afecta a esa ejecución. Por eso la segunda línea no muestra modificaciones en `variables.tf`.

**¿Cómo pudo pasar validate y fallar plan?** La estructura del proyecto era válida. El valor rechazado se proporcionó después, para un plan concreto. Una tercera comprobación pertenece al sistema operativo. El número 18080 puede superar la validación aunque el puerto ya esté ocupado.

| Situación planteada | Primera comprobación útil | Qué harías con el resultado |
|---|---|---|
| El archivo tiene una llave sin cerrar | `terraform fmt` o `terraform validate` | Leer el primer diagnóstico y cerrar el bloque correspondiente |
| La variable recibe 70000 | `terraform plan` con esa entrada | Consultar el intervalo permitido |
| Dos servicios piden 18080 | `ss -ltn` y `docker ps` | Identificar al propietario y elegir un puerto libre |
| El plan aparece correcto pero la web falla | `docker ps -a` y `curl` | Separar un contenedor detenido de una URL equivocada |

### Interpretar las acciones propuestas

```bash
terraform plan
```

| Marca | Cómo interpretarla | Decisión |
|---|---|---|
| `+` al comienzo de un recurso | Se crearía | Confirmar nombre e imagen |
| `~` | Se modificaría un valor | Revisar valor anterior y propuesto, y la acción del recurso completo |
| `-` | Se eliminaría | Identificar qué dejaría de estar disponible |
| `-/+` | Primero se destruye, luego se crea el reemplazo | Prever una interrupción |
| `(known after apply)` | El dato aún no está disponible | Verificarlo tras aplicar |

Los signos dentro de un bloque también describen sus atributos. Para contar recursos, usa la cabecera de cada recurso y el resumen del final. La sección de salidas no aumenta la cantidad de recursos.

En una copia nueva se esperan dos altas.

```text
+ docker_image.web
+ docker_container.web
Plan: 2 to add, 0 to change, 0 to destroy.
```

El resumen cuenta la imagen y el contenedor. La publicación del puerto forma parte del contenedor. El ID aparece pendiente porque se asignará al crearlo.

```bash
docker ps -a --filter name=iac-
```

La lista debe coincidir con la consulta anterior. El plan ya describe el servidor, pero hasta aquí solo se han consultado datos.

## 5. Despliegue de Nginx

### Descargar la imagen y crear el contenedor

```bash
terraform apply
```

Como el plan anterior no se guardó en un archivo, `apply` calcula otro. Comprueba que siguen apareciendo únicamente la imagen de Nginx y el contenedor `iac-terraform-web` con el puerto 18080. Si coincide, escribe `yes` y pulsa Enter. Si se propone eliminar un recurso, cancela con `no` y verifica el directorio y el estado.

Al finalizar deben aparecer dos recursos agregados. Guarda los datos del primer despliegue en variables de la terminal.

```bash
terraform output
nombre=$(terraform output -raw container_name)
url_antes=$(terraform output -raw url)
id_antes=$(terraform output -raw container_id)
imagen_antes=$(docker inspect -f '{{.Image}}' "$id_antes")
echo "$nombre $url_antes $id_antes"
```

`-raw` devuelve el valor de una salida sin las comillas que usa Terraform para presentarla. La expresión `$(...)` guarda la salida del comando en una variable de Bash. La última consulta busca en Docker la imagen asociada a ese contenedor. Con esto se pueden comparar dos identidades distintas aunque el nombre del servicio permanezca igual.

### Consultar la página desde Ubuntu

```bash
docker ps --filter "name=^/$nombre$"
curl -fsS "$url_antes" | grep '<title>'
curl -sS -o /dev/null -w '%{http_code}\n' "$url_antes"
```

En la columna `PORTS` debe aparecer `127.0.0.1:18080->80/tcp`. La primera petición filtra el HTML por su título. La segunda descarta el cuerpo con `-o /dev/null` e imprime el código HTTP. El resultado esperado es el siguiente.

```text
<title>Welcome to nginx!</title>
200
```

El título permite identificar la página predeterminada de Nginx. El código 200 por sí solo también podría corresponder a otra aplicación. Por eso se compara el contenido con el puerto publicado y el nombre del contenedor.

### Comparar el estado con Docker

```bash
terraform state list
terraform show
```

`state list` muestra las direcciones administradas en esta carpeta.

```text
docker_container.web
docker_image.web
```

En `terraform show` busca el bloque de `docker_container.web`. Compara `id` con `$id_antes` y los campos `internal` y `external` con la columna `PORTS`. Docker suele abreviar el ID en el listado. Los primeros caracteres deben coincidir.

```bash
terraform plan
```

Si los recursos conservan la configuración prevista, aparece `No changes.` Repetir la operación con las mismas entradas y sin modificaciones externas deja el servidor como estaba. Esta propiedad se conoce como idempotencia. Un plan sin cambios y una petición HTTP satisfactoria responden a preguntas diferentes. El primero compara recursos y la segunda comprueba que Nginx atiende solicitudes.

## 6. Cambio del puerto 18080 al 18090

### Cambiar una entrada y revisar el efecto

Seguimos en `terraform/lab` y mantenemos activo el primer contenedor. Comprueba que el puerto 18090 esté libre antes de copiar el ejemplo. Si ya existe `terraform.tfvars`, revisa su contenido antes de continuar. `cp -n` conserva un archivo existente.

```bash
ss -ltn
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
terraform plan
```

El archivo activo debe contener únicamente `host_port = 18090`. Terraform carga ese valor en lugar del predeterminado de `variables.tf`. El puerto interno sigue siendo 80. En la prueba con el proveedor 4.7.0 aparecieron estas líneas.

```text
# docker_container.web must be replaced
~ external = 18080 -> 18090 # forces replacement
Plan: 1 to add, 0 to change, 1 to destroy.
```

¿Por qué indica cero cambios si acabamos de editar un valor? El contador de cambios recoge modificaciones que conservan el recurso. En esta versión del proveedor, el cambio de puerto obliga a sustituir el contenedor. La eliminación y la creación se cuentan por separado. La imagen no aparece como recurso que deba reemplazarse.

La marca `-/+` indica que el contenedor actual se destruye antes de crear el siguiente. Durante ese intervalo la página puede quedar fuera de servicio. En un sistema con tráfico se podría preparar una segunda instancia con otro nombre, comprobarla y redirigir las peticiones antes de retirar la primera.

### Comprobar qué recurso se reemplazó

Si el plan afecta a otros recursos, cancela con `no`.

```bash
terraform apply
```

Confirma con `yes` solamente si se reemplaza `docker_container.web` y se conserva `docker_image.web`. Cuando termine, consulta los identificadores.

```bash
id_despues=$(terraform output -raw container_id)
url=$(terraform output -raw url)
imagen_despues=$(docker inspect -f '{{.Image}}' "$id_despues")
echo "$id_antes -> $id_despues"
echo "$imagen_antes -> $imagen_despues"
```

La primera comparación debe mostrar dos ID distintos. La segunda debe mostrar el mismo ID de imagen en ambos lados.

```bash
echo "$url_antes -> $url"
curl -sS -o /dev/null -w '%{http_code}\n' "$url"
curl --max-time 3 "$url_antes"
terraform plan
```

La URL nueva debe devolver 200. En la anterior se espera un error de conexión, porque ese puerto dejó de publicarse. Si aún responde, revisa `docker ps -a` y `ss -ltn` para identificar qué servicio lo utiliza. El último plan debe quedar sin cambios.

En la [prueba de reemplazo con Docker Desktop y motor Linux](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) se obtuvieron estos resultados. Los identificadores son propios de esa ejecución.

| Dato | Antes | Después |
|---|---|---|
| Nombre | `iac-terraform-web` | `iac-terraform-web` |
| ID abreviado | `3dcfe4efdc40` | `c6c027d7fd25` |
| Puerto publicado | 18080 | 18090 |
| Imagen consultada en Docker | `nginx:1.30-alpine` | Mismo ID de imagen |

Si solo se consulta el nombre, el reemplazo pasa inadvertido. Los ID demuestran que se creó otra instancia a partir de la misma imagen.

Consulta también el [diagnóstico del cambio de puerto](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/instructor-runbook.md) para contrastar el estado del recurso con el puerto que Docker publica.

### Retirar el servicio y verificar la limpieza

```bash
pwd
terraform state list
terraform output
```

La ruta debe terminar en `terraform/lab`. Comprueba que las dos direcciones pertenecen al taller y que la URL corresponde al puerto 18090. Si hay recursos adicionales, detente antes de ejecutar la siguiente orden.

```bash
terraform destroy
terraform state list
```

Revisa el plan de eliminación y confirma con `yes` si corresponde a los dos recursos. Después, `terraform state list` debe terminar sin enumerar direcciones. Esto se puede contrastar directamente con Docker.

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
docker image ls nginx:1.30-alpine
```

El contenedor ya no debe aparecer, ni siquiera detenido. La petición debe fallar. La imagen puede seguir en la caché porque configuramos `keep_locally = true`. Retirar la imagen del estado y borrar sus capas del disco son operaciones distintas.

## 7. Despliegue con OpenTofu

### Comparar las dos configuraciones

Renombra el archivo creado para la prueba del puerto. Así, la próxima ejecución de Terraform volverá a tomar el 18080 predeterminado. Luego compara los dos archivos de variables.

```bash
mv -n terraform.tfvars puerto-18090.tfvars
cd "$RAIZ"
diff -u terraform/lab/variables.tf opentofu/lab/variables.tf
```

`diff -u` marca con `-` las líneas del primer archivo y con `+` las del segundo. Cuando encuentra diferencias devuelve el código 1. En este caso se esperan dos diferencias en los valores predeterminados.

| Variable | Terraform | OpenTofu |
|---|---|---|
| `container_name` | `iac-terraform-web` | `iac-opentofu-web` |
| `host_port` | 18080 | 18081 |
| `image` | `nginx:1.30-alpine` | `nginx:1.30-alpine` |

```bash
cd "$RAIZ/opentofu/lab"
pwd
tofu version
cat versions.tf providers.tf main.tf
```

En `opentofu/lab` el ejecutable es `tofu` y la versión requerida es 1.13.11. El bloque de requisitos sigue llamándose `terraform`. Los recursos mantienen las mismas referencias HCL y el mismo proveedor de Docker.

```bash
tofu fmt -recursive
tofu fmt -check -recursive
tofu init
tofu validate
head -n 8 .terraform.lock.hcl
```

Aunque el motor de Docker sea el mismo, `tofu init` prepara el directorio de OpenTofu con su propio archivo de bloqueo. La separación de carpetas también permite que cada herramienta mantenga su estado local.

### Crear el segundo servidor

```bash
tofu plan
```

Se esperan dos recursos por agregar. La imagen puede existir en la caché del motor y aun así aparecer en el plan. OpenTofu todavía debe asociarla a la dirección `docker_image.web` en su propio estado. El número de altas no indica cuántas capas de imagen se descargarán.

```bash
tofu apply
```

Comprueba el nombre `iac-opentofu-web` y el puerto 18081 antes de confirmar con `yes`. Una vez termine la creación, consulta las salidas y guarda el nombre y la URL.

```bash
tofu output
nombre_tofu=$(tofu output -raw container_name)
url_tofu=$(tofu output -raw url)
```

Consulta el contenedor por su nombre exacto y prueba la dirección que devolvió OpenTofu.

```bash
docker ps --filter "name=^/$nombre_tofu$"
curl -fsS "$url_tofu" | grep '<title>'
curl -sS -o /dev/null -w '%{http_code}\n' "$url_tofu"
```

La columna `PORTS` debe mostrar `127.0.0.1:18081->80/tcp`. En la [prueba de Ubuntu](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) los dos servicios devolvieron `Welcome to nginx!` y HTTP 200. En esa prueba se mantuvieron activos a la vez para contrastar las respuestas. En este procedimiento se retira primero el de Terraform para comprobar la limpieza por separado.

```bash
tofu state list
tofu show
tofu plan
```

Las direcciones `docker_image.web` y `docker_container.web` coinciden con las que vimos en Terraform. Para distinguir los objetos hay que mirar a qué estado pertenece cada dirección y qué ID tiene asociado. `tofu show` permite consultar el contenedor de OpenTofu. El siguiente plan debe indicar que no hay cambios pendientes.

### Eliminar los recursos de OpenTofu

Revisa los dos recursos en el plan de destrucción. Confirma con `yes` únicamente si son los del laboratorio de OpenTofu.

```bash
tofu destroy
tofu state list
docker ps -a --filter "name=^/$nombre_tofu$"
curl --max-time 3 "$url_tofu"
```

Se esperan un listado de estado vacío, la ausencia del contenedor en Docker y un error de conexión al puerto 18081. Si el estado enumera algún recurso, revisa el diagnóstico de `destroy` antes de abandonar la carpeta. Borrar el archivo de estado dificultaría localizar el recurso pendiente.

## 8. Git y GitHub Actions

### Revisar los archivos que forman parte del proyecto

```bash
cd "$RAIZ"
git status --short
git --no-pager log -3 --oneline
git remote -v
```

`git status --short` debe quedar vacío en un clon limpio. Esto puede ocurrir aunque existan archivos de estado en disco, ya que Git aplica las exclusiones de `.gitignore`. `git log` muestra los tres cambios más recientes y `git remote -v` identifica el repositorio de GitHub asociado al clon.

Para revisar un ejemplo concreto, compara el commit `a0efa48` con su antecesor.

```bash
git --no-pager show --stat a0efa48
git --no-pager diff a0efa48^ a0efa48 -- terraform/ opentofu/
git check-ignore -v terraform/lab/terraform.tfstate terraform/lab/terraform.tfvars
git ls-files terraform/lab/.terraform.lock.hcl
```

El primer comando muestra qué archivos cambiaron. El segundo limita la comparación a las carpetas de infraestructura y queda vacío porque esa revisión documentó las pruebas. `git check-ignore -v` identifica las reglas que excluyen el estado y las variables. El último comando comprueba que el bloqueo del proveedor sí está versionado.

En un cambio de configuración, `git diff` permite revisar las líneas modificadas antes de seleccionarlas con `git add`. Con `git diff --cached` se comprueba qué entrará en el commit. `git commit` registra la revisión local y `git push` envía los commits al remoto cuando se dispone de permisos de escritura.

### Validación automática en GitHub

```bash
cat .github/workflows/iac-validation.yml
```

La integración continua (CI) permite repetir las mismas comprobaciones al subir un cambio. Lee el [workflow](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/.github/workflows/iac-validation.yml) en orden.

| Directiva | Efecto |
|---|---|
| `name` y `on` | Identifican el flujo y lo inician al subir cambios o abrir o actualizar una solicitud de integración. |
| `permissions / contents: read` | Limita el token a lectura del contenido. |
| `jobs / terraform / opentofu` | Separa las dos herramientas para poder diagnosticar cada una. |
| `runs-on` y `timeout-minutes` | Usa Ubuntu 24.04 y limita cada ejecución a diez minutos. |
| `strategy / fail-fast: false` | Permite observar las demás variantes aunque una falle. |
| `matrix / directory` | Genera una ejecución por carpeta y herramienta, cuatro en total. |
| `defaults / run / working-directory` | Ejecuta cada comando en la carpeta que corresponde a la matriz. |
| `steps / uses / checkout` | Descarga el código. `persist-credentials: false` evita dejar la credencial en Git. |
| `setup-terraform` y `setup-opentofu` | Instalan la versión indicada en `with`. Se desactiva el wrapper para usar directamente el binario. |
| `run … fmt -check -recursive` | Detecta formato inconsistente sin editar. |
| `run … init` | Omite el backend, evita preguntas y exige respetar el bloqueo. |
| `run … validate` | Valida la configuración sin desplegar. |

Para reproducir las comprobaciones desde la raíz, ejecuta ambos scripts. Requieren red para obtener los proveedores.

```bash
bash scripts/validate-terraform.sh
bash scripts/validate-opentofu.sh
```

### Del commit a los resultados

Abre la [validación del cambio de puerto](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49975441666) y el [cambio a0efa48](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/commit/a0efa48) en dos pestañas. El objetivo es relacionar una revisión concreta con sus pruebas, aunque la rama principal ya haya avanzado.

1. Localiza el identificador corto en el resumen del flujo. Comprueba que corresponde al commit consultado con Git.
2. Comprueba las cuatro combinaciones de la matriz. Terraform y OpenTofu se ejecutan cada uno en `lab` y `local`.
3. Abre `terraform (lab)` y despliega los pasos del trabajo. El formato comprueba la escritura de HCL, `init` obtiene el proveedor y `validate` comprueba la configuración.
4. Compara esos pasos con los comandos del despliegue. El flujo termina antes de `apply`. Las peticiones HTTP y el reemplazo se comprueban en el entorno de ejecución.

El cambio documental también activó los cuatro trabajos porque el flujo escucha los envíos al repositorio y no filtra por rutas. Para investigar un fallo de formato en `terraform (lab)`, reproduce el comando en la carpeta correspondiente.

```bash
cd "$RAIZ/terraform/lab"
terraform fmt -check -diff -recursive
git diff
cd "$RAIZ"
```

En una copia bien formateada puede no aparecer texto. Si hay diferencias, identifica el archivo antes de corregirlo con `terraform fmt`. Si el primer fallo fuera al descargar un proveedor en `init`, cambiar la sangría no resolvería el problema. Revisa la red, la versión y las sumas de verificación.

## 9. Seguridad y diagnóstico

El estado y los planes pueden contener valores confidenciales incluso si un output se oculta en pantalla. Evita mostrar estados reales. En este ejercicio solo se usan datos de prueba. En equipo conviene usar almacenamiento remoto con control de acceso y bloqueo para impedir escrituras simultáneas. Aquí cada carpeta usa estado local. Las acciones externas ejecutan código con los permisos del job. Revisa los cambios de versión y considera fijar un SHA inmutable en producción.

Si falla un comando, detente y consulta el [diagnóstico por síntomas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) antes de repetirlo.

## 10. Resultados

Al mover la publicación al puerto 18090 se conservó la imagen y cambió el ID del contenedor. El resultado concuerda con la acción `-/+` del plan. La página respondió en la nueva dirección y dejó de hacerlo en la anterior. OpenTofu permitió repetir el despliegue con las mismas referencias HCL, otro nombre y un estado independiente.

La comparación se puede repetir a partir del [registro de pruebas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md), la [tabla de comprobaciones](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/assessment-checklist.md) y los [comandos por herramienta](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/commands.md).

## Anexo. Recuperación de un archivo modificado fuera de Terraform

Para observar una diferencia entre el estado registrado y el contenido en disco, utiliza la configuración `local` en una copia limpia del proyecto. Basta con la instalación de la sección 2. Este ejemplo utiliza el proveedor `hashicorp/local` y no requiere Docker.

Entra en la configuración local de Terraform. Confirma que no existan un archivo de variables activo, un estado anterior ni un directorio generado con datos propios. Si los hay, detente y usa otra copia.

```bash
cd "$RAIZ/terraform/local"
pwd
ls -a
terraform init
terraform validate
terraform plan
```

Si el único recurso es `local_file.page` en `./generated/sitio/index.html`, aplica y confirma. Lee la versión inicial y consulta el ID.

```bash
terraform apply
archivo=$(terraform output -raw path)
echo "$archivo"
cat "$archivo"
terraform output
```

Modifica exclusivamente el HTML de esta práctica. La condición comprueba la ruta antes de escribir. La operación cambia el archivo generado y conserva intacto el código HCL.

```bash
if [ "$archivo" = "./generated/sitio/index.html" ]; then
  printf 'Cambio manual\n' > "$archivo"
  cat "$archivo"
fi
git diff -- main.tf
terraform plan
```

En la prueba de Ubuntu con `hashicorp/local` 2.9.1 apareció `Objects have changed outside of Terraform` y después `Plan: 1 to add, 0 to change, 0 to destroy.` El proveedor detectó que el contenido ya no coincidía y propuso volver a crear el archivo gestionado. En la [prueba local](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/commands.md) se cambió el título mediante una variable y el plan propuso una creación y una destrucción. La diferencia está en dónde se hizo el cambio.

Si deseas conservar una edición real, antes tendrías que decidir si se incorpora al código. En este ejercicio el cambio manual es desechable. Si el plan afecta solo al archivo previsto, acepta la recuperación.

```bash
terraform apply
cat "$archivo"
terraform output
terraform plan
```

Busca otra vez «Mi primer recurso» y un plan sin cambios. Compara el ID inicial y el recuperado. Para este recurso local, recuperar el mismo contenido puede recuperar el mismo ID. No generalices la regla de los ID de contenedores a todos los proveedores.

Revisa la propuesta de eliminación y confirma únicamente el recurso de prueba. Comprueba después la ausencia del archivo y retira las carpetas vacías.

```bash
terraform destroy
terraform state list
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
cd "$RAIZ"
```

[Fuentes y versiones](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/references.md) · [Diagnóstico](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) · [Preguntas técnicas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/defensa.md)
