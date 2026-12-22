# Taller de Terraform y OpenTofu en Linux

**Desarrollo de Software · DS2Z51 · Universidad del Valle, sede Zarzal**

Un grupo publicó una página de prueba en el puerto 18080. Otra aplicación necesita ese puerto y la página debe pasar al 18090. El grupo quiere conservar la imagen de Nginx. ¿Basta con editar un número? ¿Se interrumpe el servicio? ¿Cómo demostrar que el cambio quedó bien hecho?

Vas a tomar esa decisión con un plan de Terraform, comprobar el resultado en Docker y repetir el despliegue con OpenTofu. Al terminar tendrás una explicación respaldada por peticiones HTTP, identificadores y el historial de Git. Puedes seguir la clase con este documento y una terminal de Ubuntu, sin ver previamente el video.

[Versión Markdown del taller](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/workshop-guide.md) · [Entorno Linux](https://killercoda.com/playgrounds/scenario/ubuntu) · [Resultados de referencia](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) · [Fuentes](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/references.md)

## Cómo organizar la clase

La propuesta distribuye **67 minutos de clase práctica**. Los tiempos incluyen leer la salida, hacer predicciones, contrastarlas y resolver el ejercicio. Para trabajar con calma la primera vez, deja margen adicional para las descargas. Si se trabaja en parejas, una persona maneja la terminal y la otra anota resultados. Intercambien funciones al empezar OpenTofu.

| Tiempo orientativo | Actividad | Producto que permite comprobar el aprendizaje |
|---|---|---|
| 00–07 | [Plantear el problema](#1-el-problema-del-servidor-web) y dibujar el recorrido HTTP | Dibujo con dos puertos y una predicción |
| 07–14 | [Preparar Ubuntu](#3-preparación-en-linux) y elegir la ruta | Versiones, acceso al motor y carpeta seleccionada |
| 14–21 | [Leer el proyecto](#4-mapa-de-archivos) y escribir una salida HCL | Referencias que conectan variable, recurso y salida |
| 21–29 | [Preparar Terraform](#5-terraform-paso-a-paso) y provocar un error controlado | Diferencia entre formato, validación y plan |
| 29–36 | Crear el recurso y contrastar el estado con el sistema | ID, primera respuesta y segundo plan |
| 36–45 | [Cambiar el puerto](#experimento-de-cambio-de-puerto) o el título, verificar y limpiar | Tabla antes y después con explicación del reemplazo |
| 45–55 | [Repetir con OpenTofu](#6-repetir-la-práctica-con-opentofu) | Segundo estado, servicio comprobado y limpieza |
| 55–62 | [Revisar Git](#7-comparación-e-integración-con-git) y estudiar un trabajo de Actions | Diferencia entre validar código y probar el servicio |
| 62–67 | [Resolver el caso final](#10-reto-de-cierre) y discutir las decisiones | Diagnóstico razonado y conclusión individual |

**Organización de la sesión.** Empieza con GitHub abierto. Inicia el escenario de Ubuntu al llegar a la sección 3. Antes del minuto 55 deja limpios los dos laboratorios. Haz las consultas de Git mientras tengas terminal y termina la discusión en el navegador.

**Material de trabajo.** Necesitas un navegador, conexión a internet, una terminal Bash en Linux y un lugar para tomar notas fuera del escenario. Puedes leer y clonar el repositorio público sin entrar a GitHub. Killercoda sí puede pedir inicio de sesión.

### Hoja de observaciones

Copia esta tabla en tus notas. Escribe una predicción antes de cada prueba y cambia los puntos suspensivos por datos de tu sesión. Basta con los doce primeros caracteres de cada ID. Si trabajas con archivos, registra la ruta, el título y el ID del archivo.

| Momento | Qué espero | Qué propuso el plan | ID del recurso | URL o ruta y prueba | Qué concluyo |
|---|---|---|---|---|---|
| Terraform inicial | … | … | … | … | … |
| Sin editar nada | … | … | … | … | … |
| Cambio de una entrada | … | … | … | … | … |
| Después de destruir | … | … | … | … | … |
| OpenTofu inicial | … | … | … | … | … |
| Limpieza de OpenTofu | … | … | … | … | … |

> **Regla de trabajo.** Ejecuta un bloque, interpreta su resultado y después continúa. En una pregunta interactiva escribe `yes` únicamente si reconoces el directorio, los recursos y las cantidades previstas. Si algo difiere, responde `no` y revisa lo ocurrido. Los bloques marcados como texto son ejemplos de lectura. No se pegan en la terminal.

## 1. El problema del servidor web

El grupo necesita un servidor Nginx que pueda consultar desde la terminal de Ubuntu. Primero lo vamos a crear con Terraform. Después vamos a repetir la práctica con OpenTofu en la misma máquina.

El objetivo es administrar un recurso durante todo su ciclo de vida y explicar qué efecto tiene una decisión de configuración sobre un servicio real. Hay tres preguntas que sirven para comprobar si entendimos la práctica.

1. Si queremos un solo servidor, ¿por qué el plan muestra dos recursos?
2. Si repetimos el plan con Nginx funcionando, ¿se crea otro contenedor?
3. Si cambiamos el puerto, ¿cómo sabemos si sigue siendo el mismo contenedor?

Para responderlas vamos a comparar lo que dicen los archivos, lo que guarda cada herramienta y lo que muestra Docker. Al final revisaremos qué parte de esas pruebas se puede hacer con GitHub Actions.

## 2. Del archivo a la página web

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

### Cómo pasa una intención a convertirse en un recurso

Considera tres fuentes de información. Si difieren, hay que identificar qué representa cada una antes de tomar decisiones.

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

**Ejemplo para razonar.** Una persona elimina el contenedor desde Docker sin cambiar los archivos. La declaración sigue pidiendo un servidor. Si el proveedor detecta que desapareció, el siguiente plan puede proponer crearlo de nuevo. A esa separación entre lo declarado y lo existente se le llama *deriva* o *drift*. No elimines objetos a mano durante la práctica principal. Al final hay un ejercicio aislado para observar el fenómeno con un archivo.

### Docker, HTTP y el significado de localhost

Una imagen puede usarse para iniciar varios contenedores. Cada uno tiene su propio entorno de ejecución y su identidad. Dos instancias de Nginx pueden escuchar en su respectivo puerto 80. El conflicto aparecería al intentar publicar las dos en la misma combinación de dirección y puerto del anfitrión.

Dibuja dos filas y completa la segunda antes de consultar los archivos de OpenTofu.

```text
Ubuntu 127.0.0.1:18080  →  iac-terraform-web:80  →  página de Nginx
Ubuntu 127.0.0.1:_____  →  iac-opentofu-web:80   →  página de Nginx
```

En `http://127.0.0.1:18080/`, el protocolo es HTTP, la dirección apunta a la propia máquina, el número indica el puerto y la barra final solicita la raíz del sitio. Un código 200 indica que el servidor atendió esa petición correctamente. Un 404 implica que hubo respuesta HTTP pero la ruta solicitada no se encontró. Si curl no consigue abrir la conexión, todavía no hay una respuesta HTTP que interpretar.

**Pausa de discusión.** Un compañero ve el contenedor como activo y otro no logra consultar la página desde su portátil. ¿Pueden tener razón ambos? Sí. Una petición a 127.0.0.1 desde el portátil apunta al portátil. En esta práctica el cliente debe ejecutarse en la misma máquina Ubuntu que publica el puerto.

## 3. Preparación en Linux

Se necesita Bash, acceso HTTPS a GitHub y a los registros, y un entorno desechable. Abre [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu) y accede con tu cuenta fuera de cámara. También sirve Ubuntu local. Las sesiones temporales pueden caducar. Conserva los fuentes fuera de la sesión y revisa el tiempo disponible antes de comenzar.

En el escenario probado se observaron Ubuntu 24.04.5 LTS x86_64, Docker 29.1.3 y un contador inicial de 60 minutos. Conviene clonar al empezar y guardar las observaciones antes de que se cierre la sesión.

### Primera vez en la terminal

1. Deja este documento en una pestaña y abre el escenario de Ubuntu en otra. Espera hasta ver la terminal con un cursor. No escribas comandos en la barra de direcciones del navegador.
2. Haz clic en la terminal. Copia una línea de Bash, pégala con el atajo de tu equipo y pulsa Enter. No copies el símbolo del sistema. Espera hasta que vuelva el cursor. Si aparece `(END)`, pulsa `q` para salir de la vista.
3. Mantén la misma sesión. `pwd` muestra la ubicación, `ls -a` lista los archivos incluidos los ocultos, `cd` cambia de carpeta y `cat` permite leer un archivo. Las asignaciones como `RAIZ=$PWD` suelen terminar sin imprimir nada.
4. Cuando se indique copiar un bloque completo de varias líneas, incluye su delimitador final. Si la consola queda esperando una línea que olvidaste, cancela la entrada incompleta con Ctrl+C y comprueba qué archivo se escribió antes de repetirla.

Identifica la distribución, arquitectura y usuario. Comprueba las utilidades necesarias.

```bash
cat /etc/os-release
uname -m
id -u
command -v git curl unzip sha256sum
```

Busca `PRETTY_NAME` y el valor de `uname -m`. El instalador contempla `x86_64` y `aarch64`. Para las utilidades deben aparecer cuatro rutas. Si están las cuatro, omite el siguiente bloque de instalación de paquetes.

Si faltan paquetes en una sesión Ubuntu con usuario raíz (UID 0), actualiza el índice e instálalos. En un equipo administrado usa un entorno autorizado que ya los tenga.

```bash
apt-get update
apt-get install -y git curl unzip ca-certificates
```

Si ya clonaste el repositorio desde el README, sigue en el párrafo «Guarda la raíz». De lo contrario, descarga el proyecto y entra en su carpeta. Si usas el paquete ZIP, extrae su contenido y abre la terminal en la carpeta del README en lugar de ejecutar estas dos líneas. El ZIP permite ejecutar IaC, pero carece del historial Git.

```bash
git clone https://github.com/montanovalentina-cyber/terraform-opentofu-workshop.git
cd terraform-opentofu-workshop
```

Guarda la raíz para cambiar de laboratorio sin perder la ubicación. Lee el instalador antes de ejecutarlo. Descarga binarios oficiales para Linux x86_64 o aarch64, contrasta los ZIP con las sumas SHA-256 de las [fuentes](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/references.md) e instala en tu directorio personal. Añade ese directorio al inicio del PATH de esta terminal y verifica las versiones.

```bash
RAIZ=$PWD
cat scripts/install-linux.sh
bash scripts/install-linux.sh
export PATH="$HOME/.local/taller-iac/bin:$PATH"
bash scripts/check-prerequisites.sh
```

**Cómo leer el instalador.** En la rama `case` se selecciona la arquitectura. Después `curl` obtiene el archivo comprimido y `sha256sum -c` comprueba su contenido antes de extraerlo. Busca un `OK` por cada ZIP. Si hay una discrepancia, detente. La línea `export` añade la carpeta de instalación a los lugares donde Bash busca comandos. Solo afecta a la terminal actual.

Se esperan Terraform 1.17.3 y OpenTofu 1.13.11. El diagnóstico intenta `docker version` y `docker info --format '{{.ServerVersion}}'`. Solo el cliente instalado es insuficiente. Si responde el servidor, verifica los nombres y puertos con la lista de contenedores y los sockets en escucha.

```bash
docker ps -a
ss -ltn
```

**Punto de control.** En `docker ps -a` revisa la columna de nombres, incluidos los contenedores detenidos. En `ss -ltn` busca el puerto tras los dos puntos de la dirección local. Además de 18080 y 18081, deja libre 18090 para el cambio. Si Docker está ausente, omite las consultas al motor y usa el ejercicio de archivos. Elige **una sola** de las dos asignaciones siguientes. Ejecutar las dos deja activa únicamente la última.

Si tienes acceso al motor y están libres los nombres `iac-terraform-web` e `iac-opentofu-web` y los puertos 18080 y 18081, selecciona Docker. La URL de loopback se consulta **desde la terminal Linux**. El menú **Traffic / Ports** de Killercoda requiere que el servicio escuche fuera de localhost. Conserva el enlace a 127.0.0.1 y verifica con curl dentro de Ubuntu. No compartas enlaces de acceso al escenario.

```bash
RUTA=lab
```

Si falta Docker, se deniega el acceso o necesitas la variante sin privilegios, selecciona en su lugar el archivo HTML. Esta ruta crea un artefacto local, sin contenedor ni máquina virtual.

```bash
RUTA=local
```

## 4. Mapa de archivos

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

### Práctica de escritura en HCL

Antes de ejecutar el proyecto vamos a escribir una parte de la configuración. Entra en la carpeta elegida y confirma dónde estás.

```bash
cd "$RAIZ/terraform/$RUTA"
pwd
ls -a
cat variables.tf
cat main.tf
```

En HCL las llaves agrupan un bloque. Los argumentos a la izquierda de `=` tienen un nombre y los valores de la derecha pueden ser literales, expresiones o referencias. Las comillas de `"18080"` lo convertirían en texto. Aquí el valor se escribe como número.

```hcl
variable "host_port" {
  type    = number
  default = 18080
}
```

Este fragmento resume una variable existente. No lo pegues en la terminal ni vuelvas a declararlo. En el archivo completo hay además una condición de validación. La expresión `floor(var.host_port) == var.host_port` obliga a que el puerto sea entero. Aunque 8080.5 esté entre los límites, al redondear hacia abajo se obtiene 8080 y la igualdad resulta falsa.

En la ruta local, busca `directory` y `title`. La primera variable limita el texto a un nombre sencillo. Si se permitiera `../otra`, el usuario podría intentar escribir fuera de la carpeta prevista. La segunda evita un título vacío y algunos caracteres que se interpretarían como HTML.

**Tarea.** Añade una salida llamada `destino_de_prueba` que permita ver a dónde irá la petición o dónde se escribirá el archivo. Los dos bloques siguientes son alternativas. Usa solo el que corresponda a tu carpeta. El comando `cat` con `<<'HCL'` escribe las líneas que siguen hasta encontrar la palabra HCL sola. Copia el bloque completo, incluyendo la última línea. Las comillas evitan que Bash intente resolver las expresiones de HCL.

**Docker**, desde `terraform/lab` y solo en una copia limpia donde todavía no exista `practica.tf`.

```bash
cat > practica.tf <<'HCL'
output "destino_de_prueba" {
  value = "http://127.0.0.1:${var.host_port}"
}
HCL
```

**Archivo**, desde `terraform/local` con la misma precaución.

```bash
cat > practica.tf <<'HCL'
output "destino_de_prueba" {
  value = local_file.page.filename
}
HCL
```

Comprueba lo que escribiste y compáralo con la salida original.

```bash
cat practica.tf
cat outputs.tf
git status --short
```

Es normal ver `?? practica.tf`. Es un archivo nuevo que Git todavía no sigue. Déjalo en la carpeta hasta el primer plan. El nombre de la salida es distinto para que no choque con `url` o `path`.

**Pregunta para el grupo.** Si la salida utiliza una variable que ya tiene un valor, ¿podríamos saber la URL antes de que el servidor exista? ¿Podríamos conocer también el ID que Docker todavía no ha asignado? Anota las dos respuestas y compruébalas en el plan.

## 5. Terraform paso a paso

Usa la ruta que guardaste en RAIZ. Confirma la variante elegida y muestra la configuración. Verifica que `pwd` termina en `/terraform/$RUTA` con el valor elegido.

```bash
cd "$RAIZ/terraform/$RUTA"
pwd
cat versions.tf providers.tf variables.tf main.tf outputs.tf
```

### Preparar y revisar

`version` identifica la herramienta. `fmt` normaliza la sangría de los archivos y `-check` detecta diferencias sin reescribirlas. `init` prepara el directorio, lee el bloqueo y descarga el proveedor. `validate` contrasta sintaxis, referencias y tipos con el esquema. Aún no demuestra que el recurso funcione.

```bash
terraform version
terraform fmt -recursive
terraform fmt -check -recursive
terraform init
terraform validate
```

### Laboratorio de errores controlados

Antes de crear recursos, prueba qué ocurre con una entrada inválida. Escoge **una sola línea** según tu proveedor. La opción `-var` cambia el valor únicamente durante esa ejecución. No modifica los archivos ni crea el recurso.

**Docker**

```bash
terraform plan -var=host_port=70000
```

**Archivo**

```bash
terraform plan -var=directory=../otra
```

El resultado esperado es un diagnóstico de valor inválido. Localiza el nombre de la variable, la regla que rechazó la entrada y la línea correspondiente en `variables.tf`. Si un compañero obtuvo un plan válido, comparen el directorio actual y el comando que ejecutaron.

**¿Cómo pudo pasar validate y fallar plan?** La estructura del proyecto era válida. El valor rechazado se proporcionó después, para un plan concreto. Una tercera comprobación pertenece al sistema operativo. El número 18080 puede superar la validación aunque el puerto ya esté ocupado.

| Situación planteada | Primera comprobación útil | Qué harías con el resultado |
|---|---|---|
| El archivo tiene una llave sin cerrar | `terraform fmt` o `terraform validate` | Leer el primer diagnóstico y cerrar el bloque correspondiente |
| La variable recibe 70000 | `terraform plan` con esa entrada | Consultar el intervalo permitido |
| Dos servicios piden 18080 | `ss -ltn` y `docker ps` | Identificar al propietario y elegir un puerto libre |
| El plan aparece correcto pero la web falla | `docker ps -a` y `curl` | Separar un contenedor detenido de una URL equivocada |

### Leer el primer plan sin perderse

Con `terraform plan` sin opciones vuelves a los valores del proyecto. Lee el plan de arriba abajo y detente en estas marcas.

| Marca | Cómo interpretarla | Decisión |
|---|---|---|
| `+` al comienzo de un recurso | Se crearía | Confirmar nombre e imagen |
| `~` | Se modificaría un valor | Revisar valor anterior y propuesto, y la acción del recurso completo |
| `-` | Se eliminaría | Identificar qué dejaría de estar disponible |
| `-/+` | Primero se destruye, luego se crea el reemplazo | Prever una interrupción |
| `(known after apply)` | El dato aún no está disponible | Verificarlo tras aplicar |

Los signos dentro de un bloque también describen sus atributos. Para contar recursos, usa la cabecera de cada recurso y el resumen del final. La sección de salidas no aumenta la cantidad de recursos.

Con `plan` compara lo declarado con lo observado. Lee primero las direcciones, después los atributos y al final el resumen.

```bash
terraform plan
```

**Resultado esperado en una copia limpia.** En `lab` se van a crear dos recursos, `docker_image.web` y `docker_container.web`, con `iac-terraform-web` y puerto 18080. En `local` solo se crea `local_file.page`, con destino `./generated/sitio/index.html`. Un identificador calculado puede quedar desconocido hasta crear el recurso. Si aparece un recurso que no esperabas eliminar, detente y revisa la carpeta y el estado.

**Comprueba tu salida HCL.** En `Changes to Outputs` busca `destino_de_prueba` y compárala con `url` o `path`. La URL se calcula con un puerto conocido. El identificador del contenedor todavía depende de Docker. Si añadiste la salida, ¿por qué el número de recursos sigue igual?

Archiva el ejercicio fuera del repositorio para volver a la configuración entregada. `mktemp -d` crea un directorio temporal único. El comando `mv` mueve únicamente el archivo escrito durante esta práctica. Si omitiste la práctica de escritura, salta este bloque.

```bash
APUNTES=$(mktemp -d)
mv practica.tf "$APUNTES/practica.tf"
git status --short
terraform validate
terraform plan
```

El plan debe conservar las mismas acciones sobre los recursos. Solo desaparece la salida adicional. Si hay más diferencias, detente. En este punto puedes explicar por qué añadir un dato de consulta no crea un segundo servidor.

### Aplicar y contrastar con el recurso real

`apply` calcula otra vez el plan. Compáralo con el anterior y escribe `yes` solo si coincide. Si cambió algo, responde `no` e investiga.

```bash
terraform apply
```

`output` muestra los resultados declarados. Ejecuta después **solo el bloque de tu ruta**.

```bash
terraform output
```

**Docker.** Guarda el nombre y la URL sin comillas mediante `-raw`. `docker ps` identifica el mapeo y `curl` solicita la página al puerto publicado. Espera ver el título de bienvenida de Nginx.

```bash
nombre=$(terraform output -raw container_name)
url=$(terraform output -raw url)
docker ps --filter "name=^/$nombre$"
curl -fsS "$url" | grep '<title>'
```

Si usas Docker, obtén también el código HTTP y el identificador. En Bash, `$(...)` captura la salida de una orden. `-raw` permite guardar un valor de texto sin comillas adicionales. La tubería `|` del bloque anterior envía el HTML recibido a `grep` para encontrar el título.

```bash
curl -sS -o /dev/null -w '%{http_code}\n' "$url"
terraform output -raw container_id
```

Anota el código y el comienzo del identificador. Compara el ID con la primera columna de `docker ps`. Si obtienes un error de conexión, consulta `docker ps -a` y `docker logs "$nombre"` antes de volver a solicitar la página. Mostrar el contenedor activo y mostrar el contenido de la respuesta son comprobaciones diferentes.

**Local.** Guarda la ruta y lee el documento. Debe aparecer «Mi primer recurso». El archivo existe en disco y no hay servidor HTTP.

```bash
archivo=$(terraform output -raw path)
cat "$archivo"
```

### Inspeccionar y experimentar

En ambas rutas, `state list` enumera las direcciones administradas. `show` permite comparar los atributos guardados con lo que acabas de observar. Repite `plan` sin editar nada. Si el recurso coincide, se esperan cero cambios. Esto ilustra la idempotencia.

```bash
terraform state list
terraform show
terraform plan
```

**Solo en local**, comprueba que no exista un archivo personal de variables y copia el ejemplo sin sobrescribir. Se carga automáticamente por su nombre. Anticipa qué pasará con el ID.

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
terraform plan
```

El proveedor sustituye el archivo para cambiar el texto. Si el plan propone eliminar y volver a crear el mismo archivo, confirma el nuevo plan de `apply` y compara el ID con el primero. `cat` debe mostrar «Segunda versión».

```bash
terraform apply
terraform output
cat "$archivo"
```

### Experimento de cambio de puerto

**Solo para Docker.** Realiza esta parte con el contenedor de Terraform activo. La ruta local ya practicó el reemplazo modificando el título. Si estás en esa ruta, pasa directamente a la limpieza.

En una petición de cambio real interesa saber qué se interrumpe y qué se conserva. Antes de modificar la entrada, escribe tu hipótesis para estas cuatro propiedades.

| Propiedad | Antes | ¿Se conservará? | Después |
|---|---|---|---|
| Nombre visible | iac-terraform-web | … | … |
| ID del contenedor | … | … | … |
| ID de la imagen | … | … | … |
| Puerto de Ubuntu | 18080 | … | … |

**1. Establecer la referencia inicial.** Guarda los resultados en variables de Bash para evitar copiar identificadores largos. El comando `docker inspect` permite leer el campo Image del contenedor identificado.

```bash
url_antes=$(terraform output -raw url)
id_antes=$(terraform output -raw container_id)
imagen_antes=$(docker inspect -f '{{.Image}}' "$id_antes")
echo "$url_antes"
echo "$id_antes"
echo "$imagen_antes"
curl -sS -o /dev/null -w '%{http_code}\n' "$url_antes"
```

Espera un 200. La opción `-o /dev/null` descarta el cuerpo de la respuesta y `-w` imprime el código. Si la primera petición falla, resuelve el problema antes de evaluar un cambio de puerto.

**2. Cambiar una sola entrada.** Examina el ejemplo y comprueba de nuevo los puertos en escucha.

```bash
cat terraform.tfvars.example
ss -ltn
ls -a
```

El ejemplo debe proponer 18090. Si ese puerto está ocupado o ya hay un `terraform.tfvars` propio, no sobrescribas archivos ni detengas servicios ajenos. Usa una sesión limpia o conserva el despliegue inicial y analiza el [registro de referencia](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) antes de limpiar.

Con 18090 libre y sin un archivo activo de valores, copia el ejemplo. La opción `-n` evita sobrescribir un destino existente. Por su nombre, `terraform.tfvars` se carga automáticamente y su valor tiene prioridad sobre el predeterminado de la variable.

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
terraform plan
```

**3. Tomar una decisión.** Compara la salida con estas líneas observadas en la prueba. Pueden variar los espacios y la posición de los atributos.

```text
# docker_container.web must be replaced
~ external = 18080 -> 18090 # forces replacement
Plan: 1 to add, 0 to change, 1 to destroy.
```

¿Por qué indica cero cambios si acabamos de editar un valor? El contador de cambios recoge modificaciones que conservan el recurso. En esta versión del proveedor, el cambio de puerto obliga a sustituir el contenedor. La eliminación y la creación se cuentan por separado. La imagen no aparece como recurso que deba reemplazarse.

**Decisión de clase.** Si la página tuviera usuarios conectados, explica qué riesgo aceptarías. Un reemplazo con destrucción previa puede dejar un intervalo sin servicio. Una alternativa para debatir sería preparar otra instancia con nombre y puerto distintos, probarla y trasladar el tráfico antes de retirar la anterior. El laboratorio acepta la interrupción porque usa un servidor desechable.

**4. Aplicar y comprobar.** Revisa de nuevo la propuesta. Autoriza con `yes` solo el reemplazo de `docker_container.web` del taller.

```bash
terraform apply
```

Recoge la nueva identidad y compara ambas parejas. Observa que actualizamos `url` para que la comprobación de limpieza use la última dirección.

```bash
terraform output
id_despues=$(terraform output -raw container_id)
url=$(terraform output -raw url)
imagen_despues=$(docker inspect -f '{{.Image}}' "$id_despues")
echo "$id_antes -> $id_despues"
echo "$imagen_antes -> $imagen_despues"
echo "$url_antes -> $url"
docker ps --filter "name=^/$nombre$"
```

**5. Pedir las dos direcciones.** Prueba primero la nueva y después la anterior. Ejecuta cada orden por separado.

```bash
curl -fsS "$url" | grep '<title>'
curl -sS -o /dev/null -w '%{http_code}\n' "$url"
curl --max-time 3 "$url_antes"
terraform plan
```

Con el entorno aislado se espera el título de Nginx y HTTP 200 en 18090. La conexión a 18080 debe fallar. Si aún responde, comprueba qué escucha allí con `ss -ltn`. El último plan debería indicar `No changes`.

**Interpreta la tabla.** El nombre puede repetirse después de destruir un objeto. El ID permite comprobar que hay otro contenedor. La igualdad de los ID de imagen muestra que las dos instancias se basaron en la misma imagen. Conserva estos datos antes de limpiar.

### Destruir y comprobar

En ambas rutas, `destroy` propone retirar los recursos del estado actual. Revisa el nombre o la ruta y confirma con `yes`. La lista posterior debe quedar vacía.

```bash
terraform destroy
terraform state list
```

**Docker.** Busca también contenedores detenidos. Deben quedar solo los encabezados y la conexión debe fallar. Si hay respuesta, identifica el proceso antes de continuar. La imagen queda en caché por diseño.

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
```

**Local.** Comprueba la ausencia del archivo. `rmdir` quita únicamente carpetas vacías. Renombra la copia de variables para repetir desde el valor inicial.

```bash
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
mv -n terraform.tfvars ensayo.tfvars
```

**Solo si activaste el cambio de puerto** y ya destruiste el contenedor, aparta la copia del ejemplo para que la próxima práctica inicie en 18080. No muevas archivos personales.

```bash
mv -n terraform.tfvars ensayo-puerto.tfvars
```

## 6. Repetir la práctica con OpenTofu

### Predicción antes de ejecutar

La primera imagen puede seguir en la caché del motor. ¿Significa eso que el nuevo plan dirá cero recursos para crear? Separa dos ideas. Docker puede conservar las capas de una imagen mientras la carpeta de OpenTofu todavía no tiene ningún recurso registrado. Al leer el plan fíjate en las direcciones que OpenTofu se propone administrar. Descargar bytes y registrar un recurso son operaciones distintas.

Anota qué partes del primer ejercicio esperas reutilizar. El motor, la imagen y el formato de los archivos son conocidos. La carpeta de trabajo, la selección del proveedor y el estado pertenecen a esta segunda ejecución. En la variante de archivos recuerda que una misma ruta relativa puede apuntar a dos lugares distintos según la carpeta desde la que se resuelva.

### Comparar la configuración

Antes de iniciar, compara las entradas de las dos carpetas. `diff` muestra las líneas que cambian. En Docker vas a encontrar el otro nombre y el puerto 18081. Para el ejemplo de archivos las variables son iguales y `diff` no imprime nada.

```bash
cd "$RAIZ/opentofu/$RUTA"
pwd
diff -u "$RAIZ/terraform/$RUTA/variables.tf" variables.tf
cat versions.tf main.tf
```

El bloque de versiones todavía se llama `terraform`. Lo que cambia en la terminal es el ejecutable, `tofu`. Revisa la versión y el formato, instala el proveedor en esta carpeta y valida antes de pedir el plan.

```bash
tofu version
tofu fmt -recursive
tofu fmt -check -recursive
tofu init
tofu validate
tofu plan
```

En `lab` deben aparecer la imagen y `iac-opentofu-web`. En `local` debe aparecer un archivo bajo `opentofu/local/generated`. Si el plan coincide, aplica, confirma con `yes` y consulta los resultados.

```bash
tofu apply
tofu output
```

**Con Docker**, busca el nombre en la lista de contenedores y pide la página. El título debe ser el mismo que con Terraform, aunque la URL sea distinta.

```bash
nombre=$(tofu output -raw container_name)
url=$(tofu output -raw url)
docker ps --filter "name=^/$nombre$"
curl -fsS "$url" | grep '<title>'
```

**Con archivos**, lee el HTML y compara el título con el de la primera prueba.

```bash
archivo=$(tofu output -raw path)
cat "$archivo"
```

En ambas rutas, consulta las direcciones, revisa los atributos y vuelve a planear. El resultado esperado es `No changes`. Si aparecen cambios, mira qué atributo difiere antes de continuar.

```bash
tofu state list
tofu show
tofu plan
```

**Solo en local**, copia el ejemplo y revisa el reemplazo del archivo.

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
tofu plan
```

Si el único cambio es la sustitución prevista, acepta el plan de `apply`. Comprueba que cambió el ID y que el título es «Segunda versión».

```bash
tofu apply
tofu output
cat "$archivo"
```

**Con Docker**, anota en qué se diferencia este resultado del obtenido con Terraform. Para el recorrido de clase conserva 18081 y continúa con la limpieza. Como ampliación, puedes repetir el experimento en otra sesión desde `opentofu/lab`, sustituyendo el ejecutable `terraform` por `tofu`, conservando el nombre de archivo `terraform.tfvars` y usando el puerto 18091 del ejemplo. Guarda primero `nombre=$(tofu output -raw container_name)` y comprueba que el puerto esté libre. Después de destruir mueve únicamente la copia del ejemplo a `ensayo-puerto.tfvars`.

### Explicar el segundo estado

Completa la comparación antes de retirar el segundo recurso. En la última columna escribe un dato que puedas señalar en tu propia terminal.

| Aspecto | Terraform | OpenTofu | ¿Cómo lo comprobé? |
|---|---|---|---|
| Programa y versión previstos | terraform 1.17.3 | tofu 1.13.11 | … |
| Dirección lógica del contenedor | docker_container.web | docker_container.web | … |
| Puerto inicial en la ruta Docker | 18080 | 18081 | … |
| Ubicación del estado | Dentro de la carpeta elegida de terraform | Dentro de la carpeta elegida de opentofu | … |
| Resultado al repetir el plan | … | … | … |

**Pregunta de comprobación.** Al cerrar Terraform quedó un estado vacío. Ahora OpenTofu muestra recursos con los mismos nombres lógicos. ¿Se recuperaron los objetos anteriores? Contrasta el directorio, el ID y la URL. La coincidencia de una etiqueta como web no implica que ambos estados administren el mismo objeto.

### Retirar el recurso de OpenTofu

Para cerrar cualquiera de las dos rutas revisa qué va a retirar OpenTofu. Confirma `destroy` con `yes` y comprueba que la lista de recursos quede vacía.

```bash
tofu destroy
tofu state list
```

**Docker.** La lista debe quedar sin filas y curl debe fallar al conectar.

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
```

**Local.** Verifica que desapareció el HTML, elimina las carpetas vacías y aparta la copia del ejemplo.

```bash
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
mv -n terraform.tfvars ensayo.tfvars
```

## 7. Comparación e integración con Git

Compara los dos planes. En Docker cambian el nombre y el puerto para evitar colisiones. En local la misma ruta relativa se resuelve en dos carpetas distintas. El mismo contenido puede generar el mismo identificador de archivo. Eso no implica compartir estado. Antes de migrar un proyecto real revisa versiones, proveedores y compatibilidad del estado.

Git conserva el historial de los archivos del proyecto. GitHub aloja la copia compartida. Regresa a la raíz. `status` distingue el árbol de trabajo (archivos actuales) del área de preparación (próxima instantánea). `log` muestra los commits y `remote` identifica el destino. En un clon público basta con esta inspección.

```bash
cd "$RAIZ"
git status
git log --oneline
git remote -v
```

### Comprobar el historial sin publicar nada

Trabaja desde la raíz del clon. Antes de hacer cambios propios, identifica una revisión que ya existe. `--no-pager` devuelve el control al terminar. El primer comando resume los archivos modificados. El segundo limita la comparación a los archivos de las dos herramientas.

```bash
git --no-pager show --stat a0efa48
git --no-pager diff a0efa48^ a0efa48 -- terraform/ opentofu/
git check-ignore -v terraform/lab/terraform.tfstate terraform/lab/terraform.tfvars
git ls-files terraform/lab/.terraform.lock.hcl
```

En ese commit se actualizó la documentación de la prueba de puertos. La comparación limitada a las carpetas de infraestructura debe quedar vacía. El historial permite verificar qué versión del código se utilizó aunque cambie el texto de la guía. `check-ignore` muestra la regla que deja fuera el estado y las variables. `ls-files` comprueba que sí se sigue el bloqueo de dependencias.

**Actividad.** Clasifica estas tres propuestas antes de mirar la respuesta.

1. Subir el archivo de configuración para que otra persona conozca la imagen y el puerto.
2. Subir el estado para que el compañero obtenga exactamente el mismo ID.
3. Incluir el archivo de bloqueo y un ejemplo de variables sin secretos.

La primera y la tercera permiten repetir la práctica. La segunda puede divulgar datos y confundir dos máquinas distintas. Copiar un estado no traslada un contenedor. Cada máquina de este ejercicio debe crear y gestionar sus propios recursos.

La clase puede continuar directamente en la sección 8. El siguiente bloque muestra cómo publicaría un cambio una persona autorizada en su propio repositorio. No requiere que los participantes tengan acceso de escritura al proyecto del curso.

**Solo para quien mantiene una copia autorizada y tiene cambios propios.** En un equipo autenticado de confianza, comprueba autor y responsable del commit. Si alguno es incorrecto, detente. Revisa los cambios antes de prepararlos. `add` incluye los archivos visibles para Git y `diff --cached` muestra lo que se guardará.

```bash
git var GIT_AUTHOR_IDENT
git var GIT_COMMITTER_IDENT
git status --short
git diff
git add .
git diff --cached
```

Si hay cambios pertinentes y ningún secreto, estado, plan o dato personal, `commit` guarda la versión local. Revisa el historial y usa `push` solo si tienes autorización y la rama sigue al remoto correcto. Evita autenticarte en una terminal pública.

```bash
git commit -m "feat: add Terraform and OpenTofu workshop"
git log --oneline
git push
```

## 8. Seguir la integración continua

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

Puedes comparar con la [ejecución verificada](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49971844365) del commit `7df2ad8`. Para comprobar tu versión, abre **Actions → Validación de IaC**, selecciona el commit que muestra `git log` y abre las cuatro combinaciones. Comprueba el resultado de cada paso y copia el enlace del run. Un flujo ausente, omitido o pendiente no acredita éxito. Un resultado verde tampoco garantiza un puerto libre. Desplegar automáticamente desde propuestas de cambios daría a código sin revisar capacidad de modificar recursos.

### Lectura guiada de una ejecución real

Abre la [validación del cambio de puerto](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49975441666) y el [cambio a0efa48](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/commit/a0efa48) en dos pestañas. El objetivo es relacionar una revisión concreta con sus pruebas, aunque la rama principal ya haya avanzado.

1. Localiza el identificador corto en el resumen del flujo. Comprueba que corresponde al commit consultado con Git.
2. Cuenta los trabajos. Hay dos herramientas por dos directorios. Busca `terraform (lab)` y `opentofu (local)` y explica qué carpeta usa cada uno.
3. Abre un trabajo. Expande la instalación, el formato, la inicialización y la validación. Localiza el primer paso que depende de obtener el proveedor. Si GitHub pide entrar para consultar registros, usa la interfaz autenticada de tu cuenta o compara el YAML con la ejecución local de los scripts.
4. Busca un paso que haga una petición HTTP. Al no existir en este flujo, el resultado del trabajo no permite concluir que el puerto de tu máquina esté libre.
5. Explica por qué una modificación exclusivamente documental activó los trabajos. El disparador escucha el envío de cambios y no hay un filtro por rutas.

**Ejercicio de depuración.** Imagina que `terraform (lab)` falla en `fmt -check` y los otros tres trabajos terminan correctamente. ¿Dónde empezarías? Primero localiza el directorio que corresponde a la matriz. Reproduce ahí la revisión sin editar los archivos.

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

## 10. Reto de cierre

Un compañero entrega esta explicación: «El trabajo salió en verde en GitHub. Cambié la variable a 18090, el nombre sigue siendo el mismo y ahora la página no abre en 18080. Voy a ejecutar destroy para arreglarla».

**Trabajo individual, dos minutos.** Escribe tres preguntas que le harías antes de tocar el servidor. Para cada pregunta indica un comando o una pantalla y qué resultado cambiaría tu decisión. Incluye al menos una comprobación que no dependa de Terraform.

**Discusión en parejas, dos minutos.** Una persona defiende la hipótesis de que el servicio falló y la otra la de que el cambio funcionó. Usen los datos de sus tablas. Si siguieron la ruta local, analicen el caso equivalente de un archivo cuya ruta sigue siendo igual y cuyo título cambió.

**Cierre, un minuto.** Redacta una recomendación con esta estructura: «Consulté ___ y observé ___. Lo comparé con ___. Por eso recomiendo ___». Usa datos propios y evita copiar identificadores de la bitácora.

<details>
<summary><strong>Abrir la resolución comentada después de responder</strong></summary>

1. ¿Se ejecutó solo el flujo de GitHub o también se aplicó el plan? El flujo revisa los archivos. Busca la salida de la aplicación y el estado en la carpeta correspondiente.
2. ¿A qué dirección se envía la petición? En la sesión de Terraform, `terraform output -raw url` permite recuperar la URL gestionada. Con el servicio activo, `docker ps` comprueba el puerto realmente publicado y curl verifica si responde.
3. ¿Qué identifica al contenedor? Compara los ID anterior y actual. Un nombre igual puede corresponder a un objeto nuevo. Consulta el ID de la imagen por separado.
4. Si el puerto 18090 devuelve el contenido esperado y el 18080 quedó libre, los indicios coinciden con un cambio correcto. Hay que actualizar la dirección del cliente. Destruir eliminaría el servicio que funciona.
5. Si ambos puertos fallan, revisa si la petición se hizo dentro de Ubuntu, comprueba `docker ps -a` y consulta los registros del contenedor del taller. El diagnóstico depende de lo observado. Una ejecución verde de CI no descarta un fallo en el entorno.

Para el caso de archivos, compara la ruta, el ID y el contenido que muestra `cat`. Un archivo que conserva su ruta puede haber sido reemplazado.

</details>

### Cómo revisar el aprendizaje

Esta lista sirve para revisar el trabajo de clase. No asigna una nota ni sustituye los criterios del docente.

| Pregunta | Evidencia suficiente | Si todavía hay dudas |
|---|---|---|
| ¿Por qué aparecen dos recursos? | Señalar la referencia desde el contenedor hasta la imagen y explicar en qué orden se necesitan | Volver a `main.tf` y localizar `image_id` |
| ¿Qué hizo el plan? | Interpretar las cantidades y distinguir creación, cambio y reemplazo | Comparar el primer plan con el cambio de puerto |
| ¿Funcionó el servicio? | Mostrar URL, código y título obtenidos desde Ubuntu, o ruta y contenido del archivo | Separar la salida declarada de la comprobación externa |
| ¿Qué cambió de identidad? | Comparar dos ID y relacionarlos con el plan | Revisar la tabla antes y después |
| ¿Qué distingue las dos ejecuciones? | Ubicar CLI, carpetas, registros de proveedores y estados | Comparar `pwd`, `version` y los archivos de bloqueo |
| ¿Cómo quedó la máquina? | Estado vacío y recurso ausente, explicando qué permanece en caché | Repetir la comprobación independiente |
| ¿Qué sabe GitHub? | Identificar commit, trabajo y paso de validación, y mencionar una prueba que falta | Abrir el YAML junto a los resultados de Actions |

## Ampliación opcional: recuperar un archivo cambiado a mano

**Duración adicional sugerida de 10 a 15 minutos.** Esta práctica permite observar la deriva sin tocar un servicio. Usa una sesión limpia y una copia nueva del proyecto siguiendo la sección 3. Si ya hiciste el laboratorio local, no reutilices una carpeta con estado o valores personales.

Entra en la configuración local de Terraform. Confirma que no existan un archivo de variables activo, un estado anterior ni un directorio generado con datos propios. Si los hay, detente y usa otra copia.

```bash
cd "$RAIZ/terraform/local"
pwd
ls -a
terraform init
terraform validate
terraform plan
```

Si el único recurso es `local_file.page` en `./generated/sitio/index.html`, aplica y confirma. Lee la versión inicial y anota el ID.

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

En la prueba de Ubuntu con `hashicorp/local` 2.9.1 apareció `Objects have changed outside of Terraform` y después `Plan: 1 to add, 0 to change, 0 to destroy.` El proveedor detectó que el contenido ya no coincidía y propuso volver a crear el archivo gestionado. Compáralo con el cambio de título mediante una variable, donde el plan propuso una creación y una destrucción. La diferencia está en dónde se hizo el cambio.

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

## Conclusiones y consulta

Un cambio de una línea puede provocar una interrupción. El plan permite anticiparla, los ID permiten distinguir lo que se sustituyó y la petición al servicio permite comprobar si el resultado sirve al usuario. Git conserva la intención revisable y Actions repite las verificaciones estáticas. La máquina de ejecución aporta la evidencia que falta.

[Fuentes oficiales y versiones](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/references.md) · [Resultados observados](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/EXECUTION-LOG.md) · [Problemas frecuentes](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/troubleshooting.md) · [Preguntas de repaso](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/defensa.md) · [Guion de la práctica](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/blob/main/docs/instructor-runbook.md)
