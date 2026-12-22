# Taller de Terraform y OpenTofu en Linux

**Desarrollo de Software · DS2Z51 · Universidad del Valle, sede Zarzal**

Al cambiar el puerto de Nginx de 18080 a 18090, Docker sigue mostrando el nombre `iac-terraform-web`. ¿Sigue siendo el mismo contenedor? Para averiguarlo vamos a comparar el plan de Terraform con los identificadores que registra Docker y con la respuesta HTTP de los dos puertos.

El procedimiento parte de Ubuntu, despliega Nginx con Terraform y modifica una variable. Después se levanta el mismo servicio con OpenTofu en el puerto 18081. Después se contrastan las pruebas de la terminal con GitHub Actions. El tercer laboratorio utiliza un archivo HTML para estudiar la recuperación de cambios externos.

**Objetivos de la práctica**

- Construir una configuración HCL desde cero e identificar las dependencias entre imagen, contenedor y publicación de red.
- Interpretar un plan, aplicar un cambio y comprobar su efecto con datos del estado y peticiones HTTP.
- Comparar dos implementaciones y justificar qué condiciones habría que revisar antes de migrar un proyecto.
- Reproducir las verificaciones de GitHub Actions y explicar qué evidencia adicional aporta el laboratorio local.

[Fundamentos](#1-infraestructura-como-código) · [Linux](#2-preparación-en-linux) · [Construcción en HCL](#3-configuración-de-terraform) · [Primer plan](#4-inicialización-y-primer-plan) · [Nginx y estado](#5-despliegue-de-nginx) · [Cambio de puerto](#6-cambio-del-puerto-18080-al-18090) · [OpenTofu](#7-despliegue-con-opentofu) · [Git y Actions](#8-git-y-github-actions) · [Diagnóstico](#9-seguridad-y-diagnóstico) · [Resultados](#10-resultados) · [Archivos locales](#laboratorio-3-archivos-locales-y-recuperación-ante-cambios-externos)

## 1. Infraestructura como código

Con Docker podríamos escribir una orden para descargar una imagen y otra para arrancar el contenedor. Esa es una forma **imperativa** de trabajar. En este taller usamos una configuración **declarativa**. Escribimos qué debe existir y dejamos que la herramienta calcule los pasos. Guardar esa descripción en archivos que se pueden revisar y volver a ejecutar es la idea de *infraestructura como código* (IaC).

### El problema de reproducir un servidor

Supongamos que el equipo de desarrollo entrega una aplicación y pide a dos personas que preparen su entorno de pruebas. Ambas instalan Nginx. Una usa el puerto 18080 y otra el 8080. La primera conserva la versión utilizada por el equipo y la segunda elige otra etiqueta del registro. Las dos ven una página de bienvenida. Cuando se ejecuta la prueba de integración que consulta el 18080, una de las máquinas falla.

Para reproducir el entorno hacen falta más datos que el nombre del programa. En este caso importan el origen de la imagen, la dirección de escucha, los puertos a ambos lados de Docker y el nombre con el que se identifica el contenedor. En una aplicación con datos también habría que definir volúmenes, permisos y la comunicación con la base de datos.

La infraestructura comprende los recursos de cómputo, red y almacenamiento que permiten ejecutar el software. **Aprovisionar** significa preparar esos recursos. **Configurar** implica decidir cómo se comportarán una vez disponibles. En el laboratorio se aprovisiona un contenedor y se configura su publicación de red. La página que entrega Nginx viene dentro de la imagen. Para servir contenido propio habría que ampliar la solución, por ejemplo mediante una imagen con los archivos del sitio.

| Decisión | Operación manual | Descripción que puede revisar el equipo |
|---|---|---|
| Elegir la distribución de Nginx | Seleccionar una imagen al crear el servicio | Revisar la etiqueta en `var.image` y el ID efectivo de Docker |
| Definir quién accede | Introducir un puerto en una interfaz | Revisar `ip`, `internal` y `external` en el bloque `ports` |
| Actualizar el servidor | Modificar una instancia y recordar qué se hizo | Revisar el cambio de configuración y el plan antes de aplicarlo |
| Retirar la prueba | Buscar contenedores por nombre | Delimitar el alcance por directorio, estado e identificadores |

Automatizar una tarea repetitiva reduce errores de transcripción, aunque también permite repetir un error a gran escala. Si se escribe una dirección demasiado amplia en una plantilla, todos los entornos que la utilicen pueden heredarla. De ahí el interés de revisar el cambio en Git, validar las entradas y comprobar desde dónde se puede llegar al servicio.

### Cómo se distribuye el trabajo

```mermaid
flowchart TD
  A["Archivos HCL y variables"] --> B["Terraform u OpenTofu"]
  B <-->|"lee y actualiza"| C["Estado de la carpeta"]
  B -->|"operaciones"| D["Proveedor Docker"]
  D <-->|"API"| E["Motor de Docker"]
  E --> F["Imagen nginx:1.30-alpine"]
  F --> G["Contenedor web"]
  H["curl desde Ubuntu"] -->|"HTTP"| G
```

Las flechas representan dos recorridos. Para **crear** el servicio, la herramienta interpreta los archivos y solicita operaciones al proveedor. Para **utilizar** el servicio, el cliente envía una petición HTTP. Una vez que el contenedor está activo, cerrar la terminal que lanzó `apply` no hace que las peticiones pasen por Terraform. Si se apaga la máquina que ejecuta Docker, en cambio, la URL deja de funcionar aunque se conserve todo el código en GitHub.

Es posible distinguir ambos recorridos con una pregunta práctica. Si se pierde la conexión al registro de proveedores después del despliegue, ¿seguirá respondiendo la página? En un motor activo que ya tiene la imagen y el contenedor, la petición local puede seguir funcionando. Inicializar una copia nueva del proyecto podría fallar al descargar el proveedor. Son dependencias de etapas distintas.

### Operaciones, recursos e idempotencia

Una secuencia imperativa puede descargar una imagen y ejecutar `docker run`. Si se repite literalmente con el mismo nombre, Docker puede rechazar la segunda creación. Un programa imperativo también podría consultar primero si el nombre está ocupado, comprobar el puerto vigente y decidir cómo actuar. En ese caso habría que escribir y mantener esas decisiones en el programa.

En la configuración declarativa se describen las propiedades del recurso. La herramienta combina esas propiedades con la información que obtiene del proveedor y del estado. La ventaja se aprecia en el segundo despliegue. Si ya existe el objeto gestionado y coincide con lo pedido, se puede conservar. A esta propiedad de alcanzar el mismo resultado al repetir una operación se la llama **idempotencia**. Se comprobará ejecutando otro plan y contrastando la identidad del objeto.

Un proceso **mutable** modifica una instancia que conserva su identidad. Una estrategia **inmutable** prepara una instancia nueva a partir de una definición conocida y sustituye la anterior. El cambio de puerto de este taller ofrece un ejemplo de sustitución. Que un atributo concreto fuerce un reemplazo depende del recurso y del proveedor. El mismo símbolo de modificación dentro de un bloque puede formar parte de una actualización o de una sustitución. La cabecera del recurso resuelve la duda.

En una aplicación con datos, la diferencia es decisiva. Si el único ejemplar de un documento vive dentro del contenedor, al sustituirlo se puede perder. Separar la aplicación de su almacenamiento permite renovar el proceso sin descartar la información persistente. Aquí el contenido de bienvenida se obtiene de la imagen, por lo que la prueba admite que se elimine la instancia.

### Antecedentes de las dos herramientas

HashiCorp [presentó Terraform en 2014](https://www.hashicorp.com/en/blog/terraform-announcement) para describir recursos y calcular las operaciones necesarias para llevarlos a la configuración deseada. El programa principal interpreta el lenguaje, determina dependencias y coordina operaciones. Cada proveedor implementa las llamadas específicas de su plataforma. Esto permite utilizar una secuencia de trabajo parecida al administrar un archivo o un contenedor, aunque sus atributos y sus reglas de sustitución difieren.

En 2023 HashiCorp [anunció un cambio de licencia](https://www.hashicorp.com/en/blog/hashicorp-adopts-business-source-license). La comunidad que impulsó [la bifurcación de OpenTofu](https://opentofu.org/fork/) buscaba mantener una alternativa con licencia abierta y desarrollo comunitario. Compartir un origen explica la similitud del código que vamos a utilizar. Que ambos proyectos hayan seguido evolucionando por separado obliga a identificar las versiones exactas al comparar resultados.

La [introducción al lenguaje de Terraform](https://developer.hashicorp.com/terraform/language) y la [documentación del lenguaje de OpenTofu](https://opentofu.org/docs/language/) permiten comprobar qué construcciones reconoce cada herramienta. Si un ejemplo depende de una función incorporada en una versión posterior, primero hay que revisar la restricción de la CLI en `versions.tf`. Actualizar el proveedor por sí solo no incorpora funciones al lenguaje.

### Relación con el trabajo de desarrollo

En un equipo DevOps, quien propone cambiar el puerto puede entregar en la misma revisión la configuración y la modificación de la prueba que consulta la página. La integración continua ejecuta comprobaciones sobre cada revisión. La entrega de un cambio al entorno requiere además identificar quién puede aplicarlo, en qué entorno se hará y qué resultado obligaría a revertirlo.

En el caso de Nginx, un plan satisfactorio permite revisar los efectos previstos. Una vez aplicado el cambio, la petición al puerto nuevo comprueba el servicio desde la máquina que lo utiliza. Una segunda petición al puerto anterior detecta una publicación que haya quedado activa por error. Son tres observaciones diferentes que se conservarán durante el análisis.

### Lectura de una configuración real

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

Si se elimina un contenedor directamente desde Docker, el archivo `main.tf` sigue pidiendo que exista. El proveedor puede detectar su ausencia en el siguiente plan y proponer que se vuelva a crear. Esa diferencia entre la configuración y los recursos reales se conoce como *deriva*. En el tercer laboratorio se reproduce el caso modificando un archivo HTML.

### Docker, HTTP y el significado de localhost

Una imagen puede usarse para iniciar varios contenedores. Cada uno tiene su propio entorno de ejecución y su identidad. Dos instancias de Nginx pueden escuchar en su respectivo puerto 80. El conflicto aparecería al intentar publicar las dos en la misma combinación de dirección y puerto del anfitrión.

```text
Ubuntu 127.0.0.1:18080  →  iac-terraform-web:80  →  página de Nginx
Ubuntu 127.0.0.1:18081  →  iac-opentofu-web:80   →  página de Nginx
```

En `http://127.0.0.1:18080/`, el protocolo es HTTP, la dirección apunta a la propia máquina, el número indica el puerto y la barra final solicita la raíz del sitio. Un código 200 indica que el servidor atendió esa petición correctamente. Un 404 implica que hubo respuesta HTTP pero la ruta solicitada no se encontró. Si curl no consigue abrir la conexión, todavía no hay una respuesta HTTP que interpretar.

En Killercoda, `127.0.0.1` corresponde a la máquina de Ubuntu cuando ejecutamos `curl` en su terminal. Esa misma dirección en el navegador del portátil apunta al portátil. Por eso las consultas se realizan dentro de Ubuntu.

```mermaid
sequenceDiagram
    participant U as Cliente en Ubuntu
    participant P as Puerto publicado
    participant N as Nginx en Docker
    U->>P: GET / en 127.0.0.1:18080
    P->>N: Entrega al puerto 80
    N-->>P: HTTP 200 y documento HTML
    P-->>U: Respuesta a curl
```

El esquema resume el recorrido lógico de la conexión. Docker publica un puerto de la máquina y dirige el tráfico al puerto del contenedor. La respuesta HTTP procede de Nginx. Una publicación de puertos no convierte a Docker en un servidor que interprete las rutas del sitio.

La diferencia se puede anticipar cambiando una sola parte de la petición. Si se pide un archivo inexistente al puerto correcto, Nginx puede contestar con 404. Si se pide la raíz en un puerto cerrado, el cliente falla antes de enviar la solicitud. Una URL sintácticamente válida es compatible con ambos fallos. Para diagnosticar el problema hay que observar tanto el resultado de la conexión como el código de respuesta.

**Alcance de las evidencias.** Las imágenes de terminal muestran transcripciones de ejecuciones de comprobación. Para distinguir instalaciones se indica Ubuntu ARM64 en las pruebas de archivos y Docker Desktop en las de contenedores. El [registro de Ubuntu en Killercoda](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) conserva la prueba en Linux x86_64. En las transcripciones automatizadas se filtran líneas y se utiliza `-auto-approve` en copias desechables. En la práctica interactiva sigue los bloques de Bash del texto, revisa el plan completo y confirma cada operación por separado.

## 2. Preparación en Linux

La práctica utiliza [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu) o una máquina de pruebas con Bash, Docker y acceso a GitHub, a los registros de proveedores y a Docker Hub. Mantén abierta la misma terminal durante cada despliegue. En un entorno temporal, completa la retirada de los recursos antes de cerrar la sesión. Para retomar el siguiente laboratorio en una sesión nueva, repite la preparación y vuelve a definir `RAIZ` desde el clon. Ejecuta las órdenes línea por línea, especialmente cuando `apply` o `destroy` pidan confirmación.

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

![Ubuntu ARM64 y versiones instaladas para el laboratorio de archivos.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/01.png)

*Figura 1. Ubuntu ARM64 y versiones instaladas para el laboratorio de archivos.*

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

### Escritura de la configuración desde un directorio vacío

El ejercicio siguiente reconstruye los archivos de la carpeta `terraform/lab` en un directorio temporal. Al terminar se compara cada archivo con su equivalente del proyecto y se vuelve al clon. De esta forma el despliegue utiliza los bloqueos de proveedores que están en Git y queda un único estado responsable del servicio.

```bash
CONSTRUCCION=$(mktemp -d)
echo "$CONSTRUCCION"
mkdir -p "$CONSTRUCCION/terraform/lab"
cd "$CONSTRUCCION/terraform/lab"
pwd
ls -A
```

Comprueba que `pwd` corresponde a la carpeta recién creada y que el listado está vacío. Ejecuta completos los bloques que empiezan por `cat >`. La redirección `>` escribe un archivo y reemplaza su contenido si existe. El delimitador `'HCL'` evita que Bash intente sustituir las expresiones del lenguaje. La última línea `HCL` cierra la entrada y debe quedar sola. En un editor también se puede crear cada archivo pegando únicamente el contenido entre los delimitadores.

#### Paso 1. Identificar la herramienta y el proveedor

```bash
cat > versions.tf <<'HCL'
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
HCL
```

HCL organiza los datos mediante **bloques**, **argumentos** y **expresiones**. Un bloque tiene un tipo, puede tener etiquetas y encierra su contenido entre llaves. Un argumento asigna una expresión a un nombre. En este archivo `terraform` es un bloque, `required_version` es un argumento y `"= 1.17.3"` es una cadena que contiene una restricción. El primer signo igual realiza la asignación. El que está entre comillas exige una versión exacta.

En `required_providers`, `docker` es el nombre local que usaremos en esta configuración. El objeto situado a su derecha identifica el origen y la versión de la extensión. La parte `kreuzwerker` identifica al publicador y `docker` al proveedor. Para resolver la dirección completa, cada herramienta utiliza su registro predeterminado cuando se omite el servidor. Más adelante se puede comprobar el resultado en el archivo de bloqueo de cada directorio.

```bash
cat > providers.tf <<'HCL'
provider "docker" {}
HCL
```

Este bloque configura la instancia predeterminada del proveedor. Dejarlo vacío significa utilizar los parámetros predeterminados y los que correspondan al entorno. Por eso es importante comprobar con qué motor estamos trabajando. Si el contexto apunta a un equipo remoto, la dirección de loopback del contenedor publicado pertenecería a ese equipo. Para esta práctica el motor debe ser local al entorno de prueba.

#### Paso 2. Escribir los recursos y reconocer sus referencias

```bash
cat > main.tf <<'HCL'
# Mantener la imagen en caché evita borrar una copia compartida.
resource "docker_image" "web" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "web" {
  name  = var.container_name
  image = docker_image.web.image_id

  # El servicio solo escucha en el equipo que ejecuta Docker.
  ports {
    internal = 80
    external = var.host_port
    ip       = "127.0.0.1"
  }
}
HCL
```

Lee la declaración `resource "docker_container" "web"` de izquierda a derecha. El tipo de bloque es `resource`, la primera etiqueta identifica la clase de objeto y la segunda es un nombre lógico elegido por quien escribe la configuración. El nombre lógico `web` se puede repetir en una imagen y en un contenedor porque la dirección incluye el tipo. Dos bloques del mismo tipo de recurso con la misma etiqueta en el mismo módulo producirían un conflicto.

| Expresión | Interpretación al crear el servicio |
|---|---|
| `name = var.image` | Selecciona una etiqueta de imagen a partir de la entrada |
| `keep_locally = true` | Activa un comportamiento booleano del proveedor |
| `name = var.container_name` | Define el nombre visible en Docker |
| `image = docker_image.web.image_id` | Lee un atributo calculado de la imagen que administra esta configuración |
| `ports { … }` | Agrupa los valores de una publicación de red dentro del recurso |
| `internal = 80` | Usa un número literal porque el proceso de la imagen escucha ahí |
| `external = var.host_port` | Permite modificar el puerto del equipo sin reescribir el bloque |
| `ip = "127.0.0.1"` | Restringe la publicación a la interfaz local de IPv4 |

Al escribir una referencia sin comillas, el intérprete puede seguirla hasta el valor que la origina. Si escribiéramos `"var.image"`, se entregaría literalmente ese texto como nombre de imagen. El archivo seguiría conteniendo una cadena válida. Es un ejemplo de un error que puede pasar la inspección de tipos y hacerse evidente al leer el plan o al intentar obtener la imagen.

#### Paso 3. Definir las entradas

```bash
cat > variables.tf <<'HCL'
variable "image" {
  type    = string
  default = "nginx:1.30-alpine"
}
variable "container_name" {
  type    = string
  default = "iac-terraform-web"
}
variable "host_port" {
  type    = number
  default = 18080
  validation {
    condition     = var.host_port >= 1024 && var.host_port <= 65535 && floor(var.host_port) == var.host_port
    error_message = "Elige un puerto entero entre 1024 y 65535."
  }
}
HCL
```

El bloque `variable` identifica una entrada. El argumento `type` establece qué clase de dato se espera. `default` permite omitir el valor durante la ejecución. Si se retira el valor predeterminado, habrá que proporcionar el dato por otro mecanismo. En una ejecución interactiva podría aparecer una solicitud en la terminal. En un proceso automático con la entrada desactivada la ausencia de una variable requerida genera un error.

La validación del puerto contiene una decisión propia de este proyecto. La configuración reserva el intervalo inferior a 1024 y admite hasta 65535. La expresión `floor(var.host_port) == var.host_port` excluye números que tienen parte fraccionaria. Los tres criterios tienen que cumplirse a la vez. El error escrito en `error_message` explica la corrección al usuario.

#### Paso 4. Devolver los valores útiles

```bash
cat > outputs.tf <<'HCL'
output "url" {
  value = "http://127.0.0.1:${var.host_port}"
}
output "container_name" {
  value = docker_container.web.name
}
output "container_id" {
  value = docker_container.web.id
}
HCL
```

La primera salida combina texto fijo con una expresión entre `${` y `}`. Este mecanismo se conoce como interpolación. En las otras dos salidas el valor completo se obtiene de un atributo del contenedor, por lo que basta con escribir la referencia. El nombre puede anticiparse a partir de la entrada, pero el ID depende de la creación efectiva por parte de Docker.

Devolver el ID simplifica una comprobación posterior. El consumidor de la salida puede preguntar a Docker por ese objeto sin conocer toda la estructura interna de la configuración. Si cambia la forma de construir el nombre, el consumidor seguirá consultando `container_id` mientras se mantenga ese contrato.

#### Paso 5. Preparar una variación y comparar los archivos

```bash
cat > terraform.tfvars.example <<'HCL'
host_port = 18090
HCL
```

```bash
terraform fmt -check -diff
for archivo in versions.tf providers.tf main.tf variables.tf outputs.tf terraform.tfvars.example
do
  diff -u "$RAIZ/terraform/lab/$archivo" "$archivo"
done
cd "$RAIZ/terraform/lab"
pwd
```

En la comparación, una línea que empieza por `-` pertenece al original y una línea que empieza por `+` a la copia. Si no aparece texto y no hay errores, los archivos coinciden. Si aparecen diferencias, distingue un cambio de sangría de una modificación funcional. Una línea que cambia `internal` a 18090 alteraría el destino dentro del contenedor. La variación que se estudiará más adelante solo modifica `external`.

El directorio temporal queda como copia de estudio sin recursos asociados. OpenTofu se reconstruirá en otro directorio. A partir de aquí la terminal debe estar otra vez en el directorio original de Terraform.

## 4. Inicialización y primer plan

```mermaid
flowchart LR
    F["fmt"] --> I["init"]
    I --> V["validate"]
    V --> P["plan"]
    P --> R{"¿Coincide el alcance?"}
    R -->|Revisar| F
    R -->|Aprobar| A["apply"]
    A --> C["Estado, Docker y HTTP"]
    C --> N["Nuevo plan"]
    N -->|Cambio pendiente| R
    N -->|Fin de la prueba| D["destroy"]
    D --> E["Comprobar la retirada"]
```

La secuencia representa el trabajo de una persona en la terminal. El paso de revisión es una decisión. Si un plan indica una destrucción inesperada, conviene revisar las entradas y el estado antes de avanzar. El hecho de que el programa pueda ejecutar el cambio no determina que el cambio sea el adecuado.

### Laboratorio 1. Identidad y disponibilidad de Nginx

El primer laboratorio termina cuando se puede explicar por qué el servidor conservó el nombre después de cambiar el puerto. Para responder hacen falta una lectura inicial del estado, una petición de control y una medición posterior al cambio. Trabaja en `terraform/lab` hasta completar la retirada del recurso en la sección 6.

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

![Directorio de Terraform, proveedor instalado y validación correcta.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-init.png)

*Figura 2. Directorio de Terraform, proveedor instalado y validación correcta.*

### Verificar una expresión antes de desplegar

La consola de Terraform permite evaluar expresiones en el contexto del módulo. Una vez realizado `init`, se puede consultar el valor de entrada con estas órdenes desde Bash.

```bash
terraform console <<< 'var.host_port'
terraform console <<< 'floor(18080.5) == 18080.5'
terraform console <<< '"http://127.0.0.1:${var.host_port}"'
```

Con las entradas iniciales se esperan `18080`, `false` y `"http://127.0.0.1:18080"`. El operador `<<<` entrega una expresión por la entrada estándar de la consola y después la cierra. Así se puede probar el cálculo de una salida sin publicar un puerto. Si la primera expresión devuelve 18090, comprueba si se activó el ejemplo antes de llegar al cambio de puerto.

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

![El valor 70000 se rechaza. Con las entradas predeterminadas se crean dos recursos.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-alta.png)

*Figura 3. El valor 70000 se rechaza. Con las entradas predeterminadas se crean dos recursos.*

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

![El ID b7173eed6cab coincide entre Docker y el estado. Nginx responde HTTP 200.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-http.png)

*Figura 4. El ID b7173eed6cab coincide entre Docker y el estado. Nginx responde HTTP 200.*

### Cómo se conserva la identidad del recurso

En este proyecto el estado local se guarda en `terraform.tfstate` dentro del directorio de trabajo. La dirección `docker_container.web` permite reconocer el bloque de configuración, mientras que el identificador que devuelve Docker permite consultar un contenedor específico. El estado mantiene esa asociación entre una ejecución y la siguiente.

```mermaid
flowchart TD
    A["Dirección en HCL: docker_container.web"] --> B["Asociación en el estado"]
    B --> C["ID de la instancia anterior"]
    C --> D["El proveedor consulta Docker"]
    D --> E{"¿Existe el objeto?"}
    E -->|Sí| F["Comparar atributos con HCL"]
    E -->|No| G["Proponer creación si sigue declarado"]
    F --> H["Conservar, modificar o reemplazar"]
    H --> I["Aplicar y guardar el resultado"]
    G --> I
```

La comparación supone que seguimos en el mismo directorio y utilizamos el mismo estado. Si creamos una segunda carpeta con los mismos archivos HCL, esa carpeta puede carecer de la asociación con la instancia anterior. El nombre ya ocupado puede provocar un conflicto al intentar crear el contenedor. Esta es la razón por la que la copia de construcción se utilizó para comparar archivos y el despliegue se realizó desde un solo directorio.

#### Consultar un recurso concreto

```bash
terraform state show docker_container.web
docker inspect -f '{{.Id}} {{.Name}} {{.State.Status}}' "$id_antes"
docker port "$id_antes" 80/tcp
```

En el primer comando busca `id`, `name` y el bloque `ports`. El segundo pregunta directamente al motor por el objeto cuyo ID se guardó durante el despliegue. En la respuesta de Docker el nombre puede llevar una barra inicial. El tercer comando debe indicar `127.0.0.1:18080`. Si se consulta la misma dirección después del reemplazo, el estado debe contener el ID nuevo.

#### Interpretar la representación JSON

`terraform show -json` produce una representación para programas. Puede revelar información sensible, por lo que este ejemplo se limita al laboratorio local y filtra campos en memoria. Utiliza Python 3 si está disponible. En una sesión Ubuntu desechable con UID 0 se puede instalar con `apt-get install -y python3` tras actualizar los índices. Si no está disponible, las consultas anteriores permiten hacer la comparación a mano.

```bash
command -v python3
terraform show -json | python3 -c '
import json, sys
estado = json.load(sys.stdin)
print("Formato", estado["format_version"])
raiz = estado["values"]["root_module"]
for recurso in raiz.get("resources", []):
    print(recurso["address"], recurso["type"], recurso["values"].get("id", "")[:12])
'
```

El primer nivel indica la versión del formato de intercambio. Dentro de `values` están los valores representados. `root_module` corresponde al módulo que estamos ejecutando y `resources` contiene una lista de objetos. El programa recorre esa lista, obtiene la dirección y el tipo y muestra solo el principio del identificador. Si existieran módulos hijos habría que recorrer también sus recursos. El código está limitado deliberadamente a la estructura del taller.

La [representación JSON documentada](https://developer.hashicorp.com/terraform/internals/json-format) permite analizar la salida sin acoplar el programa al formato interno del archivo de estado. Leerla para una verificación es distinto de editar manualmente el estado. Un cambio manual en un ID puede dejar a la herramienta consultando otro objeto.

#### Qué hacer si se interrumpe una aplicación

Supongamos que la descarga de la imagen termina y luego falla la creación del contenedor porque otro proceso ocupó el puerto. La operación puede dejar trabajo parcialmente completado. Antes de repetirla, consulta `terraform state list`, `docker ps -a` y `terraform plan`. Si la imagen ya está registrada y falta el contenedor, el plan siguiente puede proponer una sola alta. La diferencia con el plan inicial es coherente con el recurso que sí llegó a crearse.

| Observación | Interpretación que hay que comprobar | Decisión |
|---|---|---|
| Hay ID en el estado y Docker lo reconoce | Se conserva la asociación | Revisar atributos y consultar HTTP |
| El estado contiene un ID que Docker no encuentra | Posible eliminación externa o motor equivocado | Confirmar el contexto y consultar un plan antes de recrear |
| El nombre está ocupado y el estado está vacío | Otro proyecto puede administrar el objeto | Localizar al responsable y verificar el directorio |
| El archivo de estado falta después de un cambio de equipo | Puede faltar el acceso al almacenamiento original | Recuperar el estado correcto antes de aplicar |
| El nombre coincide y el ID cambió | Pudo ocurrir una sustitución | Contrastar el plan, el nuevo ID y la disponibilidad |

Para una pérdida de estado, el punto de partida es detener las escrituras y confirmar el entorno afectado. Si el proyecto utiliza un almacén con versiones, se identifica la última copia coherente y se contrasta con el inventario real. Si no hay respaldo, se evalúa la importación de los recursos compatibles con el proveedor. Tanto la restauración como la importación requieren revisar el plan antes de autorizar una nueva aplicación. Crear otra copia vacía del estado puede agravar la situación.

La [documentación del estado de Terraform](https://developer.hashicorp.com/terraform/language/state) desarrolla la relación entre direcciones y objetos remotos. El laboratorio de archivos al final reproduce una modificación externa sin intervenir el servidor.

## 6. Cambio del puerto 18080 al 18090

### Comprobar un fallo HTTP con el contenedor activo

Antes de sustituir el contenedor todavía podemos separar un error de aplicación de un fallo de red. Solicita una ruta que no forma parte de la página predeterminada.

```bash
curl -sS -o /dev/null -w '%{http_code}\n' "$url_antes/recurso-inexistente-iac.html"
curl -sS -o /dev/null -w '%{http_code}\n' "$url_antes/"
```

Con la imagen del ejercicio se espera un 404 en la primera consulta y un 200 en la segunda. Se mantiene el mismo destino de red y solo varía la ruta. El primer resultado demuestra que hubo una respuesta HTTP. Después del reemplazo se repetirá la petición al puerto retirado y se observará un fallo en otra etapa de la comunicación.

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

### Revisar la precedencia de las entradas

En un directorio limpio, el valor predeterminado es 18080. Al activar `terraform.tfvars` se utilizará 18090. Un argumento explícito de `plan` permite evaluar otra opción sin tocar el archivo. Compara los dos planes antes de aplicar.

```bash
terraform plan -var=host_port=18092
terraform plan
```

Busca el valor de `external` en los dos planes y comprueba si el segundo vuelve a proponer 18090. La primera orden solo estudia una alternativa. No se desplegará el 18092. Si se necesitara aplicar esa alternativa habría que conservar las mismas entradas al ejecutar el cambio. Un plan sin guardar no modifica los valores que utilizará una orden posterior.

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

![La acción de reemplazo cambia el ID a 277e405bda86 y la publicación a 18090.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-port.png)

*Figura 5. La acción de reemplazo cambia el ID a 277e405bda86 y la publicación a 18090.*

### Retirar el servicio y verificar la limpieza

```bash
pwd
terraform state list
terraform output
```

La ruta debe terminar en `terraform/lab`. Comprueba que las dos direcciones pertenecen al taller y que la URL corresponde al puerto 18090. Si hay recursos adicionales, detente antes de ejecutar la siguiente orden. Revisa el plan de eliminación y confirma con `yes` solo si corresponde a los dos recursos previstos.

```bash
terraform destroy
```

Después de confirmar la eliminación, revisa el estado.

```bash
terraform state list
```

`terraform state list` debe terminar sin enumerar direcciones. Esto se puede contrastar directamente con Docker.

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
docker image ls nginx:1.30-alpine
```

El contenedor ya no debe aparecer, ni siquiera detenido. La petición debe fallar. La imagen puede seguir en la caché porque configuramos `keep_locally = true`. Retirar la imagen del estado y borrar sus capas del disco son operaciones distintas.

![El puerto anterior deja de responder. Tras la retirada también se cierra 18090 y se conserva la imagen.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-fin.png)

*Figura 6. El puerto anterior deja de responder. Tras la retirada también se cierra 18090 y se conserva la imagen.*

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

### Laboratorio 2. Reconstruir el servicio con otra herramienta

La pregunta de esta segunda implementación es qué debe cambiar para administrar un servicio equivalente sin intervenir el estado del primero. El punto de partida es el clon original con Terraform ya retirado. La práctica utiliza otro directorio, otro nombre de contenedor y un puerto distinto. Así se pueden contrastar las decisiones de las dos herramientas con el mismo proveedor.

### Decisiones que influyen en la selección de la herramienta

| Aspecto | Terraform en este proyecto | OpenTofu en este proyecto |
|---|---|---|
| Programa | `terraform` 1.17.3 | `tofu` 1.13.11 |
| Desarrollo | HashiCorp mantiene Terraform | Proyecto comunitario bajo la Linux Foundation |
| Licencia de la versión utilizada | [Business Source License 1.1](https://github.com/hashicorp/terraform/blob/v1.17.3/LICENSE) | [Mozilla Public License 2.0](https://github.com/opentofu/opentofu/blob/v1.13.11/LICENSE) |
| Origen resuelto para Docker | `registry.terraform.io/kreuzwerker/docker` | `registry.opentofu.org/kreuzwerker/docker` |
| Código compartido por el ejemplo | Bloques HCL de imagen, contenedor, entradas y salidas | Mismos tipos de bloques y referencias |
| Almacenamiento utilizado | Estado local en `terraform/lab` | Estado local en `opentofu/lab` |
| Protección de la información | Evaluar controles del backend, permisos y tratamiento de datos sensibles | Además se puede configurar [cifrado de estado y planes](https://opentofu.org/docs/language/state/encryption/) en la herramienta |

El código de ambas versiones se puede consultar públicamente. Para seleccionar una herramienta, una empresa que ofrece un servicio comercial a terceros debe revisar las condiciones de la versión que distribuirá o integrará. La licencia del programa, la de un proveedor externo y la de un módulo descargado son decisiones distintas. En este laboratorio se utiliza la CLI de cada proyecto desde una terminal propia.

En OpenTofu el cifrado requiere configuración y gestión de las claves. Aquí se trabaja con el almacenamiento local predeterminado. Instalar OpenTofu por sí solo no activa ese cifrado. Si una organización lo exige, también debe comprobar cómo se recuperan los datos, quién administra las claves y cómo se validan las copias de respaldo.

Para un equipo que ya tiene módulos, controles de aprobación y una plataforma de ejecución integrados con Terraform, el primer costo a estudiar es reproducir esos controles y probar las dependencias. Para un proyecto nuevo que exige una herramienta con licencia abierta, la gobernanza de OpenTofu puede tener más peso. En ambos escenarios conviene ensayar con cargas representativas y contrastar la calidad de las actualizaciones, el soporte disponible y el costo de mantener las integraciones.

### Crear los archivos de OpenTofu a mano

El bloque prepara el directorio y deja una copia independiente para comparar con Git. Comprueba que el listado final esté vacío antes de escribir.

```bash
CONSTRUCCION_TOFU=$(mktemp -d)
mkdir -p "$CONSTRUCCION_TOFU/opentofu/lab"
cd "$CONSTRUCCION_TOFU/opentofu/lab"
pwd
ls -A
```

La versión se declara dentro de `terraform` también en OpenTofu. Sustituir el nombre del bloque por el del ejecutable rompería la estructura esperada por el lenguaje. La versión requerida corresponde a la CLI que se está utilizando en esta carpeta.

```bash
cat > versions.tf <<'HCL'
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
HCL
```

```bash
cat > providers.tf <<'HCL'
provider "docker" {}
HCL
```

Las dos entradas que distinguen el servicio son `container_name` y `host_port`. El valor de `image` y la condición de validación se conservan. Si ambos servidores debieran funcionar a la vez, cambiar solamente el puerto dejaría un conflicto entre los nombres de Docker.

```bash
cat > variables.tf <<'HCL'
variable "image" {
  type    = string
  default = "nginx:1.30-alpine"
}
variable "container_name" {
  type    = string
  default = "iac-opentofu-web"
}
variable "host_port" {
  type    = number
  default = 18081
  validation {
    condition     = var.host_port >= 1024 && var.host_port <= 65535 && floor(var.host_port) == var.host_port
    error_message = "Elige un puerto entero entre 1024 y 65535."
  }
}
HCL
```

Los recursos se enlazan con la referencia al atributo `image_id`. La misma expresión permite probar si el segundo proveedor resuelve correctamente la dependencia. Conservar el orden y el contenido del bloque facilita revisar las diferencias que sí afectan el despliegue.

```bash
cat > main.tf <<'HCL'
# Mantener la imagen en caché evita borrar una copia compartida.
resource "docker_image" "web" {
  name         = var.image
  keep_locally = true
}

resource "docker_container" "web" {
  name  = var.container_name
  image = docker_image.web.image_id

  # El servicio solo escucha en el equipo que ejecuta Docker.
  ports {
    internal = 80
    external = var.host_port
    ip       = "127.0.0.1"
  }
}
HCL
```

El consumidor del servicio puede seguir consultando las tres salidas. El comando para leerlas cambia a `tofu output`. El ejemplo de variables queda inactivo hasta que se decida estudiar un segundo reemplazo.

```bash
cat > outputs.tf <<'HCL'
output "url" {
  value = "http://127.0.0.1:${var.host_port}"
}
output "container_name" {
  value = docker_container.web.name
}
output "container_id" {
  value = docker_container.web.id
}
HCL
```

```bash
cat > terraform.tfvars.example <<'HCL'
host_port = 18091
HCL
```

```bash
tofu fmt -check -diff
for archivo in versions.tf providers.tf main.tf variables.tf outputs.tf terraform.tfvars.example
do
  diff -u "$RAIZ/opentofu/lab/$archivo" "$archivo"
done
cd "$RAIZ/opentofu/lab"
pwd
```

Si no aparecen diferencias, la nueva configuración reproduce los archivos del repositorio. Vuelve a comprobar el directorio antes de inicializar. Al igual que en Terraform, mantén la copia temporal sin desplegar para evitar que dos estados intenten administrar un mismo nombre.

```bash
tofu fmt -recursive
tofu fmt -check -recursive
tofu init
tofu validate
head -n 8 .terraform.lock.hcl
```

Aunque el motor de Docker sea el mismo, `tofu init` prepara el directorio de OpenTofu con su propio archivo de bloqueo. La separación de carpetas también permite que cada herramienta mantenga su estado local.

![OpenTofu resuelve el proveedor a través de su propio registro.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-init.png)

*Figura 7. OpenTofu resuelve el proveedor a través de su propio registro.*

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

![El segundo contenedor se crea con el ID abreviado 38ca48c3721f.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-alta.png)

*Figura 8. El segundo contenedor se crea con el ID abreviado 38ca48c3721f.*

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

![La publicación 18081 dirige la consulta al puerto 80. El plan posterior queda sin cambios.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-http.png)

*Figura 9. La publicación 18081 dirige la consulta al puerto 80. El plan posterior queda sin cambios.*

### Extensión del laboratorio. Contrastar la sustitución en OpenTofu

La comprobación básica termina en el puerto 18081. Para investigar si la regla de reemplazo también se reproduce con la otra CLI, se puede realizar esta variación antes de destruir. Si se omite, continúa con la retirada del servidor. Si se realiza, comprueba que 18091 esté libre y que no exista un archivo de variables activo en esta carpeta.

```bash
ss -ltn
ls -a
anterior_tofu=$(tofu output -raw container_id)
origen_tofu=$url_tofu
imagen_tofu=$(docker inspect -f '{{.Image}}' "$anterior_tofu")
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
tofu plan
```

El archivo debe indicar `host_port = 18091`. Revisa que el único reemplazo sea el contenedor. Si se conserva la imagen y no hay recursos ajenos, ejecuta `tofu apply` y confirma la propuesta. Después compara el puerto, el ID y la imagen.

```bash
tofu apply
```

```bash
nuevo_tofu=$(tofu output -raw container_id)
url_tofu=$(tofu output -raw url)
echo "$anterior_tofu -> $nuevo_tofu"
echo "$imagen_tofu"
docker inspect -f '{{.Image}}' "$nuevo_tofu"
curl -sS -o /dev/null -w '%{http_code}\n' "$url_tofu"
curl --max-time 3 "$origen_tofu"
tofu plan
```

La consulta a 18091 debe devolver 200 y la anterior debe fallar. Al actualizar `url_tofu` se conserva la URL que corresponde al servicio activo para la comprobación posterior a `destroy`. Mantén el archivo de variables hasta retirarlo. Si se renombra antes, un plan normal volverá a proponer el puerto predeterminado.

![Prueba adicional de reemplazo en OpenTofu con el puerto 18091.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-port.png)

*Figura 10. Prueba adicional de reemplazo en OpenTofu con el puerto 18091.*

### Eliminar los recursos de OpenTofu

Revisa los dos recursos en el plan de destrucción. Confirma con `yes` únicamente si son los del laboratorio de OpenTofu.

```bash
tofu destroy
```

Tras la eliminación, verifica el estado y la última URL activa.

```bash
tofu state list
docker ps -a --filter "name=^/$nombre_tofu$"
curl --max-time 3 "$url_tofu"
```

Se esperan un listado de estado vacío, la ausencia del contenedor en Docker y un error de conexión al puerto 18081. Si el estado enumera algún recurso, revisa el diagnóstico de `destroy` antes de abandonar la carpeta. Borrar el archivo de estado dificultaría localizar el recurso pendiente.

Si activaste el ejemplo de OpenTofu, guarda el archivo de la prueba una vez retirados los recursos.

```bash
if [ -f terraform.tfvars ] && [ ! -f puerto-18091.tfvars ]; then
  mv -n terraform.tfvars puerto-18091.tfvars
fi
```

![Retirada de la variante con cambio de puerto. Los dos recursos salen del estado.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-fin.png)

*Figura 11. Retirada de la variante con cambio de puerto. Los dos recursos salen del estado.*

### Qué faltaría para una migración

En este laboratorio OpenTofu creó un contenedor propio. Una migración plantearía una condición más exigente. El equipo tendría que conservar la asociación con los objetos que ya gestiona Terraform y comprobar que se puede cambiar de herramienta sin reemplazar recursos por accidente.

La [guía de migración de OpenTofu](https://opentofu.org/docs/v1.13/intro/migration/migration-guide/) debe contrastarse con la versión de origen, el backend y los proveedores concretos. Las restricciones exactas de `versions.tf` que usamos aquí impiden tomar indistintamente cualquier CLI para ejecutar una carpeta. Compartir sintaxis no garantiza que una conversión entre estas versiones sea adecuada.

1. **Inventariar las dependencias.** Identificar las versiones, los proveedores, los módulos, el almacenamiento del estado y los procesos automáticos que escriben en él. Incluir otros proyectos que consuman salidas de ese estado.
2. **Definir una referencia.** Obtener un plan sin cambios con la herramienta de origen y guardar, en almacenamiento protegido, el código y una copia recuperable del estado. Si el plan ya propone cambios, explicarlos antes de atribuirlos a la herramienta nueva.
3. **Probar en un entorno independiente.** Utilizar recursos de prueba y una copia controlada del procedimiento. Dos copias del mismo estado que apuntan a producción siguen describiendo objetos reales. Aislar solo el archivo no aísla los recursos.
4. **Examinar el primer plan de destino.** Contrastar direcciones, versiones de proveedores, atributos calculados y acciones. Una propuesta de recrear el servicio sin una razón prevista obliga a detener la transición.
5. **Validar la operación y el regreso.** Probar un cambio pequeño y reversible, consultar el servicio, volver a comprobar el plan y verificar el mecanismo de recuperación. Antes del corte definitivo debe quedar un único proceso autorizado para escribir.

Un criterio de aceptación para una migración real sería conservar el ID de un contenedor que no necesitaba cambios. Nuestro segundo servidor recibió un ID distinto porque se construyó como recurso independiente. Esa evidencia sirve para comparar implementaciones, pero no acredita una migración de estado.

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
| `runs-on` y `timeout-minutes` | Usa Ubuntu 24.04 y establece un límite de ejecución por trabajo. |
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

![Los cuatro trabajos del commit 3d5b9f4 finalizaron correctamente.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/actions.png)

*Figura 12. Los cuatro trabajos del commit 3d5b9f4 finalizaron correctamente.*

```mermaid
flowchart TD
    A["push o pull request"] --> B["GitHub Actions"]
    B --> C["Terraform en Ubuntu"]
    B --> D["OpenTofu en Ubuntu"]
    C --> E["terraform/lab"]
    C --> F["terraform/local"]
    D --> G["opentofu/lab"]
    D --> H["opentofu/local"]
    E --> I["Resultado de cada trabajo"]
    F --> I
    G --> I
    H --> I
    I --> J["Revisión del cambio"]
```

Cada rama de la matriz ejecuta su propia instalación, revisión de formato, inicialización y validación. En una solicitud de integración se pueden estudiar los resultados antes de incorporar el cambio. El alcance se lee directamente en el [archivo YAML del repositorio](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/.github/workflows/iac-validation.yml).

### Reproducir un fallo de formato de manera aislada

Un cambio que solo afecta a los espacios puede bloquear la integración aunque el servicio funcionara igual. Para observar esa diferencia sin modificar los archivos de trabajo, crea una copia de `providers.tf` en una carpeta temporal.

```bash
cd "$RAIZ"
PRUEBA_FMT=$(mktemp -d)
printf 'provider    "docker"    {}\n' > "$PRUEBA_FMT/providers.tf"
terraform fmt -check -diff "$PRUEBA_FMT"
echo "$?"
```

La primera comprobación debe listar el archivo y mostrar el cambio de espacios. El valor de `$?` corresponde al comando inmediatamente anterior. Un código distinto de cero permite que una tarea automática detecte la diferencia. El siguiente bloque corrige la copia y compara el resultado con la declaración original.

```bash
terraform fmt "$PRUEBA_FMT"
terraform fmt -check -diff "$PRUEBA_FMT"
echo "$?"
diff -u "$RAIZ/terraform/lab/providers.tf" "$PRUEBA_FMT/providers.tf"
git status --short
```

Se espera un código cero tras la segunda verificación y una comparación vacía. La prueba reproduce la causa de un fallo de formato en un archivo pequeño. Un error de conexión al registro ocurre en otra fase. En ese caso hay que estudiar el resultado de `init` y la conectividad del ejecutor.

### Qué se aprobaría para entregar el cambio

Para una revisión que mueve el puerto hay que identificar también al consumidor de esa URL. Si una prueba externa sigue apuntando al puerto anterior, el repositorio puede superar los cuatro trabajos y la aplicación seguir siendo inaccesible para quien la utiliza. Conviene asociar a la solicitud una comparación de planes, la respuesta HTTP en el puerto nuevo y la confirmación de que se retiró el anterior.

En una entrega automatizada a un entorno compartido, el equipo debe revisar qué identidad aplica el cambio, cómo se limita su acceso y qué versión del código se aprobó. Si la configuración cambia después de la revisión, el equipo debe volver a examinar el alcance. El flujo actual se mantiene limitado a validar las dos herramientas y sus directorios.

## 9. Seguridad y diagnóstico

Las acciones externas ejecutan código con los permisos del job. Revisa los cambios de versión y considera fijar un SHA inmutable en producción.

Si falla un comando, detente y consulta el [diagnóstico por síntomas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) antes de repetirlo.

### Estado local, colaboración y recuperación

Un estado local es fácil de consultar en un laboratorio individual. En un equipo, dos copias que parten del mismo punto pueden terminar asociadas a recursos diferentes. La configuración de un backend remoto permite centralizar el estado. La posibilidad de bloquear escrituras depende del backend seleccionado. Hay que verificarlo en su documentación y comprobar qué sucede al ejecutar dos operaciones concurrentes en un entorno de pruebas.

| Elemento | Contenido | Tratamiento propuesto |
|---|---|---|
| Archivos `.tf` | Recursos y reglas compartidas | Revisión por Git, sin credenciales incrustadas |
| `.terraform.lock.hcl` | Selección y sumas de proveedores | Versionar por directorio y revisar las actualizaciones |
| `.terraform/` | Dependencias descargadas y datos de inicialización | Regenerar en cada entorno |
| `terraform.tfvars` | Valores concretos del entorno | Conservar fuera del repositorio en esta práctica |
| Estado y respaldos | Identificadores y atributos que pueden ser sensibles | Acceso limitado, almacenamiento protegido y recuperación probada |
| Plan guardado | Propuesta y datos usados para calcularla | Tratar como información sensible y controlar su conservación |

Pese a la palabra `lock` en el nombre, el archivo `.terraform.lock.hcl` selecciona dependencias. El [bloqueo del estado](https://developer.hashicorp.com/terraform/language/state/locking) coordina las escrituras de distintas ejecuciones. Borrar el archivo de dependencias para intentar resolver un bloqueo del estado confunde dos mecanismos independientes.

Otra distinción importante es la diferencia entre ocultar un dato y proteger su almacenamiento. Marcar una salida como sensible limita cómo se muestra en determinados contextos. Los archivos de estado y los planes todavía pueden contener el valor. Consulta el [tratamiento de datos sensibles](https://developer.hashicorp.com/terraform/language/manage-sensitive-data) y la [configuración de almacenamiento remoto](https://developer.hashicorp.com/terraform/language/state/backends) antes de trasladar este ejemplo a un proyecto con credenciales.

### Diagnóstico por etapa

El primer mensaje de error suele indicar qué evidencia falta. Registrar la carpeta, el comando, la primera línea del diagnóstico y el resultado después de corregirlo permite distinguir problemas que al principio se parecen.

| Síntoma | Comprobación inicial | Cómo decidir el siguiente paso |
|---|---|---|
| `command not found` | `command -v terraform tofu` y `echo "$PATH"` | Si el binario está instalado, vuelve a exportar la ruta en la sesión activa |
| La versión de la CLI es incompatible | `pwd`, `cat versions.tf` y `tofu version` o `terraform version` | Compara la carpeta, la herramienta y la restricción antes de editar código |
| `init` falla al obtener un proveedor | Lee el origen, la versión y el registro del diagnóstico | Comprueba red y bloqueo. Conserva la verificación de integridad |
| El cliente de Docker responde pero el motor falla | `docker version` y `docker context show` | Verifica el contexto y el acceso autorizado al motor |
| `Invalid value for variable` | Localiza la regla de `validation` y el valor utilizado | Identifica si procede de un archivo o de la línea de órdenes |
| El puerto está ocupado | `ss -ltn` y `docker ps -a` | Identifica al propietario. Evita intervenir servicios de terceros |
| `curl` devuelve 404 | Repite con la ruta raíz y observa las cabeceras con `curl -i` | Revisa el recurso solicitado y el contenido del sitio |
| `curl` devuelve el error 7 | Compara la URL, el estado del contenedor y el puerto publicado | Determina si el servicio debía estar activo o ya fue retirado |
| El plan anuncia una destrucción imprevista | Comprueba directorio, variables, estado y el último cambio en Git | Cancela y explica la diferencia antes de volver a aplicar |
| El estado aparece bloqueado | Identifica el proceso y el entorno que adquirieron el bloqueo | Espera la operación legítima y coordina la recuperación con el responsable |

Un ejemplo observado durante las pruebas fue la ejecución de los validadores desde una carpeta que no contenía `scripts/`. Instalar de nuevo las herramientas no habría resuelto el error. La comprobación de `pwd` permitió volver a la raíz con `cd "$RAIZ"` y ejecutar el script correcto. El [registro de ejecución](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) incluye también un problema de verificación de proveedores al cambiar de plataforma.

## 10. Resultados

### Interpretación de los resultados

El puerto que se anuncia al usuario forma parte de la configuración del contenedor. Al pasar de 18080 a 18090, el nombre lógico `docker_container.web` y el nombre visible `iac-terraform-web` se mantuvieron. La asociación con el ID físico cambió. La imagen se conservó y fue posible atender la petición en el nuevo puerto sin reconstruir la página. Si el criterio de éxito se hubiera limitado al nombre, la sustitución habría pasado inadvertida.

En la comprobación adicional con OpenTofu se repitió el cambio de 18081 a 18091. Ambos planes identificaron el mismo atributo como causa de sustitución. El hecho de utilizar la misma versión del proveedor ayuda a explicar esa coincidencia. Para atribuir diferencias a una CLI habría que mantener constantes las entradas, el proveedor y las condiciones de ejecución. Comparar la duración de las descargas de una primera ejecución con una segunda que ya dispone de la imagen en caché produciría una conclusión poco útil.

| Pregunta | Evidencia que la responde | Límite de la observación |
|---|---|---|
| ¿Se modificó el destino de las peticiones? | Puerto en Docker y prueba HTTP en la URL nueva | Se comprobó desde la máquina local |
| ¿Se aprovechó la imagen existente? | Igualdad del ID de imagen antes y después | La etiqueta podría apuntar a otro contenido en una descarga futura |
| ¿Se conservó la instancia? | Comparación entre los ID de contenedor | Describe estos recursos con el proveedor probado |
| ¿Se alcanzó la configuración esperada? | Un segundo plan sin cambios | Hay que probar también el comportamiento de la aplicación |
| ¿Se eliminó el servicio? | Estado vacío, ausencia del contenedor y error de conexión | Las capas de la imagen pueden permanecer en caché |
| ¿Se puede revisar el cambio en equipo? | Historial de Git y cuatro trabajos de validación | La entrega a producción requiere controles adicionales |

### Aplicación en un entorno compartido

Si el servidor alojara una aplicación utilizada por otras personas, el cambio de puerto afectaría a clientes, pruebas y reglas de red. Habría que decidir si se conserva una dirección estable mediante un proxy, si se preparan dos instancias en paralelo y cómo se comprueba la nueva antes de retirar la anterior. En el laboratorio se pudo interrumpir el servicio porque la página era desechable. El plan muestra el orden de sustitución, pero no mide cuánto duró la interrupción ni cuántas peticiones se perdieron.

La configuración también tiene límites deliberados. La publicación se restringe a loopback. La página no utiliza una base de datos, certificados, almacenamiento persistente ni autenticación. Una prueba local satisfactoria aporta evidencia sobre Docker, las herramientas y la ruta consultada. Para extender el diseño a una red corporativa habría que definir el origen de las peticiones autorizadas, la gestión de identidades y el tratamiento de los datos antes de abrir el servicio.

### Caso de análisis

Un equipo quiere conservar la URL que utilizan sus clientes aunque tenga que renovar la imagen. ¿Qué parte del diseño conviene mantener estable? Una respuesta posible es mantener el punto de entrada del cliente y separar de él la identidad de los contenedores. Se podría crear la nueva instancia con otro nombre, comprobar su contenido en un puerto alternativo y actualizar el destino del intermediario. Si la prueba falla, el tráfico puede permanecer en la instancia anterior. Para justificar la decisión hay que identificar qué recurso seguirá recibiendo las peticiones y qué comprobación autoriza retirar el servidor antiguo.

El laboratorio de archivos permite contrastar esta conclusión con un recurso diferente. En un contenedor el identificador permite distinguir instancias. En un archivo gestionado con el proveedor local el contenido ayuda a explicar por qué un identificador puede volver a aparecer al recuperar la versión original.

La comparación se puede repetir a partir del [registro de pruebas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md), la [tabla de comprobaciones](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/assessment-checklist.md) y los [comandos por herramienta](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/commands.md).

## Laboratorio 3. Archivos locales y recuperación ante cambios externos

Esta práctica permite trabajar en Ubuntu incluso cuando no se dispone del motor de Docker. Requiere la instalación de la sección 2, el clon y acceso al registro para obtener `hashicorp/local`. Desde la raíz del proyecto se utilizarán las dos carpetas `local`. El resultado será un archivo HTML en disco. Abrirlo con `cat` verifica el contenido. Para ofrecerlo por HTTP haría falta un servidor.

La comparación tiene dos partes. Primero se modifica el título mediante la configuración y se observa lo que hace el proveedor. Después se modifica el archivo generado directamente y se estudia cómo se recupera el contenido declarado. El archivo inicial y el final pueden tener el mismo nombre en ambos casos. El plan permite entender por qué se llega a resultados diferentes.

### Construir la página desde un directorio vacío

Para esta parte se puede utilizar un directorio temporal nuevo. Los siguientes archivos reproducen la configuración de `terraform/local` y se comprobarán antes de ejecutar el laboratorio desde el clon.

```bash
PAGINA=$(mktemp -d)
cd "$PAGINA"
pwd
ls -A
```

```bash
cat > versions.tf <<'HCL'
# Esta carpeta tiene su propio estado y su propia selección de proveedor.
terraform {
  required_version = "= 1.17.3"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "= 2.9.1"
    }
  }
}
HCL
```

```bash
cat > providers.tf <<'HCL'
provider "local" {}
HCL
```

En esta configuración la extensión se llama `local`. La CLI de Terraform conserva su restricción y el proveedor cambia a `hashicorp/local` 2.9.1. El recurso que se administrará será `local_file`. Al cambiar el tipo de objeto también cambian los argumentos necesarios para construirlo.

```bash
cat > variables.tf <<'HCL'
variable "directory" {
  type    = string
  default = "sitio"
  validation {
    condition     = can(regex("^[a-z0-9_-]+$", var.directory))
    error_message = "Usa solo minúsculas ASCII, números, guion o guion bajo."
  }
}
variable "title" {
  type    = string
  default = "Mi primer recurso"
  validation {
    condition     = length(trimspace(var.title)) > 0 && !can(regex("[<>&]", var.title))
    error_message = "Escribe texto simple sin etiquetas ni entidades HTML."
  }
}
HCL
```

La variable `directory` acepta un solo componente de ruta. La expresión regular admite letras minúsculas, números, guiones y el carácter de subrayado. Una expresión como `../otra` incorpora puntos y una barra, por lo que se rechaza. En el título, `trimspace` permite reconocer una entrada compuesta únicamente por espacios. La condición adicional limita el ejemplo a texto simple. Para contenido arbitrario entregado por usuarios haría falta un tratamiento de HTML adecuado a cada contexto.

```bash
cat > main.tf <<'HCL'
# El proveedor crea los directorios padre que falten.
resource "local_file" "page" {
  filename             = "${path.module}/generated/${var.directory}/index.html"
  content              = "<!doctype html><html lang='es'><meta charset='utf-8'><title>${var.title}</title><h1>${var.title}</h1></html>\n"
  file_permission      = "0644"
  directory_permission = "0755"
}
HCL
```

`path.module` identifica la carpeta del módulo. El proveedor forma la ruta bajo `generated` y crea los directorios padre que falten. La interpolación de `var.title` aparece en el título del documento y en el encabezado visible. Los permisos `0644` permiten lectura y escritura al propietario y lectura al resto. En un directorio, el permiso de ejecución de `0755` permite atravesarlo. El contenido del ejercicio es público y no debe incluir secretos.

```bash
cat > outputs.tf <<'HCL'
output "path" {
  value = local_file.page.filename
}
output "file_id" {
  value = local_file.page.id
}
HCL
```

```bash
cat > terraform.tfvars.example <<'HCL'
title = "Segunda versión"
HCL
```

La salida `path` permite obtener la ubicación sin volver a construir la ruta en Bash. `file_id` ofrece un segundo dato para comparar versiones del contenido. En este recurso el identificador está relacionado con el contenido. No tiene las mismas propiedades que un ID de contenedor asignado al crear una instancia.

```bash
terraform fmt -check -diff
for archivo in versions.tf providers.tf main.tf variables.tf outputs.tf terraform.tfvars.example
do
  diff -u "$RAIZ/terraform/local/$archivo" "$archivo"
done
cd "$RAIZ"
diff -u terraform/local/versions.tf opentofu/local/versions.tf
diff -u terraform/local/main.tf opentofu/local/main.tf
```

La primera comparación entre carpetas debe mostrar la versión de la CLI requerida. La segunda debe quedar vacía. Para reconstruir también la variante de OpenTofu utiliza una copia del directorio recién escrito y cambia exclusivamente la restricción. Así queda claro qué parte corresponde al programa y qué parte al recurso.

```bash
PAGINA_TOFU=$(mktemp -d)
cp "$PAGINA"/*.tf "$PAGINA/terraform.tfvars.example" "$PAGINA_TOFU/"
sed 's/= 1\.17\.3/= 1.13.11/' "$PAGINA/versions.tf" > "$PAGINA_TOFU/versions.tf"
tofu fmt -check -diff "$PAGINA_TOFU"
for archivo in versions.tf providers.tf main.tf variables.tf outputs.tf terraform.tfvars.example
do
  diff -u "$RAIZ/opentofu/local/$archivo" "$PAGINA_TOFU/$archivo"
done
```

### Crear, modificar y retirar el HTML

Ejecuta primero la variante de Terraform. Cuando hayas terminado la limpieza, repite el procedimiento con la segunda pareja de valores. `CLI` guarda el nombre del ejecutable que se invocará y `CARPETA` identifica el directorio que contiene su configuración.

```bash
CLI=terraform
CARPETA=terraform
cd "$RAIZ/$CARPETA/local"
pwd
ls -a
```

Para la segunda ejecución utiliza el siguiente bloque en lugar del anterior. Si es la primera vuelta, sáltalo.

```bash
CLI=tofu
CARPETA=opentofu
cd "$RAIZ/$CARPETA/local"
pwd
ls -a
```

Comprueba que no haya contenido propio en `generated`, un estado que administre otros archivos ni un `terraform.tfvars` activo. Ante cualquier duda utiliza un clon nuevo. El primer plan con una ruta inválida debe fallar. El siguiente, con los valores originales, debe indicar una sola creación.

```bash
"$CLI" init
"$CLI" validate
"$CLI" plan -var=directory=../otra
"$CLI" plan
```

Localiza el atributo `filename`. La ruta esperada es `./generated/sitio/index.html`. Revisa también que el título sea «Mi primer recurso». Confirma la creación con `yes` si coincide.

```bash
"$CLI" apply
```

```bash
archivo=$("$CLI" output -raw path)
inicial=$("$CLI" output -raw file_id)
echo "$archivo $inicial"
cat "$archivo"
"$CLI" state list
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
"$CLI" plan
```

El nuevo valor es «Segunda versión». En la prueba con la versión 2.9.1 del proveedor se propuso una creación y una destrucción para `local_file.page`. El nombre del archivo se mantiene. La variación está en su contenido. Si el alcance corresponde exclusivamente a la página de prueba, confirma el cambio.

```bash
"$CLI" apply
```

```bash
final=$("$CLI" output -raw file_id)
echo "$inicial -> $final"
cat "$archivo"
"$CLI" plan
```

Busca el título actualizado en `title` y en `h1`, dos identificadores distintos y un plan sin cambios. Si la ruta no coincide con la prevista, revisa la configuración antes de continuar. Al terminar, confirma la eliminación de la página de prueba.

```bash
"$CLI" destroy
```

```bash
"$CLI" state list
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
mv -n terraform.tfvars titulo-local.tfvars
cd "$RAIZ"
```

`rmdir` solo retira directorios vacíos. Si falla, revisa su contenido y conserva cualquier archivo ajeno. El cambio de nombre del archivo de variables deja nuevamente activo el valor predeterminado. Repite la práctica con OpenTofu y compara las dos salidas. Pueden coincidir los identificadores de dos páginas idénticas aunque cada herramienta esté trabajando sobre un archivo ubicado en un directorio diferente.

![Terraform modifica el título conservando la ruta de la página.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/terraform-local.png)

*Figura 13. Terraform modifica el título conservando la ruta de la página.*

![OpenTofu reproduce el cambio de título en su propio directorio.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/opentofu-local.png)

*Figura 14. OpenTofu reproduce el cambio de título en su propio directorio.*

### Recuperar el archivo tras una edición manual

Después de la limpieza anterior, vuelve a `terraform/local`. Un archivo de estado vacío de la ejecución anterior es admisible. Si hay un estado previo, comprueba con `terraform state list` que no queden recursos. Mantén desactivado el archivo de variables y comprueba que no exista una página propia en la ruta de prueba.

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
```

Después de confirmar la eliminación, revisa el estado.

```bash
terraform state list
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
cd "$RAIZ"
```

![La recuperación restaura el ID inicial del archivo y deja el plan sin cambios.](https://raw.githubusercontent.com/montanovalentina-cyber/terraform-opentofu-workshop/main/evidence/terminal/deriva.png)

*Figura 15. La recuperación restaura el ID inicial del archivo y deja el plan sin cambios.*

### Comparación final de los tres laboratorios

Con Nginx, la dirección del recurso se conservó aunque Docker asignó un contenedor nuevo. En OpenTofu, la misma dirección lógica apareció en otro estado, con administración independiente. En el archivo local, recuperar el texto original permitió recuperar también el identificador de contenido. Para interpretar un ID hay que conocer el tipo de recurso, el proveedor y el estado que lo contiene.

[Galería y transcripciones de las pruebas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/tree/main/evidence) · [Registro de ejecución](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md)

[Fuentes y versiones](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/references.md) · [Diagnóstico](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) · [Preguntas técnicas](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/defensa.md)
