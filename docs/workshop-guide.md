# Infrastructure as Code with Terraform and OpenTofu: A Practical Linux Lab

Universidad del Valle · Sede Zarzal · Desarrollo de Software · Grupo DS2Z51

## 1. El problema

Dos personas reciben la instrucción «levanta una página de prueba». Una publica el puerto 80 y otra el 8080. ¿Cómo saber qué debía quedar, qué existe y qué se puede retirar? En este taller usarás archivos revisables para responder las tres preguntas en Linux. Elige una sola ruta para comparar ambas herramientas en igualdad de condiciones.

**Objetivo general.** Gestionar el ciclo de vida de un recurso reproducible y verificarlo con una observación independiente.

**Objetivos específicos.** Leer una configuración HCL, anticipar un plan, relacionar cada recurso con su estado, verificar la limpieza e integrar una revisión automática en GitHub.

**Resultados de aprendizaje.** Al terminar podrás justificar por qué se crean uno o dos recursos, demostrar qué ocurre al repetir el plan y distinguir una validación correcta de un servicio disponible.

## 2. Conceptos para leer el laboratorio

- **Infraestructura como código (IaC)** guarda la descripción de recursos en archivos que pueden revisarse, repetirse y compararse. En un enfoque imperativo indicarías cada orden para descargar, crear y arrancar. En el declarativo describes qué imagen y puerto deben existir. La herramienta calcula las operaciones.
- **Terraform** es la herramienta de IaC de HashiCorp. **OpenTofu** es una bifurcación de código abierto bajo la Linux Foundation. Ambos leen HCL, un lenguaje de bloques y atributos, y comparten muchos proveedores. Mantienen versiones, registros y decisiones de desarrollo independientes.
- Un **provider** es el complemento que traduce operaciones hacia Docker o el sistema de archivos. Un **resource** identifica un objeto administrado. En `docker_container.web` la primera parte es el tipo y la segunda es el nombre lógico.
- Una **variable** aporta una entrada con tipo y valor predeterminado. Un **output** permite consultar una propiedad calculada después de aplicar.
- El **state** relaciona direcciones lógicas con objetos reales. La configuración expresa la intención, el estado recuerda los vínculos y el proveedor consulta la realidad. Una modificación manual puede provocar una diferencia llamada *drift*.
- **Git** conserva versiones locales. **GitHub** aloja el repositorio compartido. La integración continua (CI) usa **GitHub Actions** para ejecutar verificaciones repetibles con cada propuesta.

```text
HCL + estado + lectura del proveedor → plan → revisión humana → apply
                                            ↓
                             verificar → nuevo plan → destroy
```

## 3. Preparación en Linux

Se necesita Bash, acceso HTTPS a GitHub y a los registros, y un entorno desechable. Abre [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu) y accede con tu cuenta fuera de cámara. También sirve Ubuntu local. Las sesiones temporales pueden caducar. Conserva los fuentes fuera de la sesión y revisa el tiempo disponible antes de comenzar.

En el escenario probado se observaron Ubuntu 24.04.5 LTS x86_64, Docker 29.1.3 y un contador inicial de 60 minutos. Para una demostración de 67 minutos, presenta el contexto antes de iniciar el escenario y termina en GitHub después de limpiar los recursos.

Identifica la distribución, arquitectura y usuario. Comprueba las utilidades necesarias.

```bash
cat /etc/os-release
uname -m
id -u
command -v git curl unzip sha256sum
```

Si faltan paquetes en una sesión Ubuntu con usuario raíz (UID 0), actualiza el índice e instálalos. En un equipo administrado usa un entorno autorizado que ya los tenga.

```bash
apt-get update
apt-get install -y git curl unzip ca-certificates
```

Clona la copia pública y entra en ella. Si usas el paquete ZIP, extrae su contenido y abre la terminal en la carpeta del README en lugar de ejecutar estas dos líneas. El ZIP permite ejecutar IaC, pero carece del historial Git.

```bash
git clone https://github.com/montanovalentina-cyber/terraform-opentofu-workshop.git
cd terraform-opentofu-workshop
```

Guarda la raíz para cambiar de laboratorio sin perder la ubicación. Lee el instalador antes de ejecutarlo. Descarga binarios oficiales para Linux x86_64 o aarch64, contrasta los ZIP con las sumas SHA-256 de las [fuentes](references.md) e instala en tu directorio personal. Añade ese directorio al inicio del PATH de esta terminal y verifica las versiones.

```bash
RAIZ=$PWD
cat scripts/install-linux.sh
bash scripts/install-linux.sh
export PATH="$HOME/.local/taller-iac/bin:$PATH"
bash scripts/check-prerequisites.sh
```

Se esperan Terraform 1.17.3 y OpenTofu 1.13.11. El diagnóstico intenta `docker version` y `docker info --format '{{.ServerVersion}}'`. Solo el cliente instalado es insuficiente. Si responde el servidor, verifica los nombres y puertos con la lista de contenedores y los sockets en escucha.

```bash
docker ps -a
ss -ltn
```

Si tienes permiso sobre el motor y están libres los nombres del taller y los puertos 18080 y 18081, selecciona Docker. La URL de loopback se consulta **desde la terminal Linux**. El menú **Traffic / Ports** de Killercoda requiere que el servicio escuche fuera de localhost. Conserva el enlace a 127.0.0.1 y verifica con curl dentro de Ubuntu. No compartas enlaces de acceso al escenario.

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

## 5. Terraform paso a paso

Trabaja desde la raíz del proyecto. Entra en la variante elegida y muestra la configuración. Verifica que `pwd` termina en `/terraform/$RUTA` con el valor elegido.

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

Con `plan` compara lo declarado con lo observado. Lee primero las direcciones, después los atributos y al final el resumen.

```bash
terraform plan
```

**Resultado esperado en una copia limpia.** En `lab` busca dos altas, `docker_image.web` y `docker_container.web`, con `iac-terraform-web` y puerto 18080. En `local` busca una alta, `local_file.page`, con destino `./generated/sitio/index.html`. Un identificador calculado puede quedar desconocido hasta crear el recurso. Si ves una baja imprevista, detente y revisa la carpeta y el estado.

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

El proveedor sustituye el archivo para cambiar el texto. Si ves una alta y una baja sobre la misma dirección, confirma el nuevo plan de `apply` y compara el ID con el primero. `cat` debe mostrar «Segunda versión».

```bash
terraform apply
terraform output
cat "$archivo"
```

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

## 6. OpenTofu paso a paso

Vuelve al directorio raíz guardado. El nuevo directorio tiene otro estado. Predice el resultado de la primera ejecución aunque ya hayas completado Terraform. Entra en la variante elegida y muestra la configuración. Verifica que `pwd` termina en `/opentofu/$RUTA` con el valor elegido.

```bash
cd "$RAIZ/opentofu/$RUTA"
pwd
cat versions.tf providers.tf variables.tf main.tf outputs.tf
```

### Preparar y revisar

`version` identifica la herramienta. `fmt` normaliza la sangría de los archivos y `-check` detecta diferencias sin reescribirlas. `init` prepara el directorio, lee el bloqueo y descarga el proveedor. `validate` contrasta sintaxis, referencias y tipos con el esquema. Aún no demuestra que el recurso funcione.

```bash
tofu version
tofu fmt -recursive
tofu fmt -check -recursive
tofu init
tofu validate
```

Con `plan` compara lo declarado con lo observado. Lee primero las direcciones, después los atributos y al final el resumen.

```bash
tofu plan
```

**Resultado esperado en una copia limpia.** En `lab` busca dos altas, `docker_image.web` y `docker_container.web`, con `iac-opentofu-web` y puerto 18081. En `local` busca una alta, `local_file.page`, con destino `./generated/sitio/index.html`. Un identificador calculado puede quedar desconocido hasta crear el recurso. Si ves una baja imprevista, detente y revisa la carpeta y el estado.

### Aplicar y contrastar con el recurso real

`apply` calcula otra vez el plan. Compáralo con el anterior y escribe `yes` solo si coincide. Si cambió algo, responde `no` e investiga.

```bash
tofu apply
```

`output` muestra los resultados declarados. Ejecuta después **solo el bloque de tu ruta**.

```bash
tofu output
```

**Docker.** Guarda el nombre y la URL sin comillas mediante `-raw`. `docker ps` identifica el mapeo y `curl` solicita la página al puerto publicado. Espera ver el título de bienvenida de Nginx.

```bash
nombre=$(tofu output -raw container_name)
url=$(tofu output -raw url)
docker ps --filter "name=^/$nombre$"
curl -fsS "$url" | grep '<title>'
```

**Local.** Guarda la ruta y lee el documento. Debe aparecer «Mi primer recurso». El archivo existe en disco y no hay servidor HTTP.

```bash
archivo=$(tofu output -raw path)
cat "$archivo"
```

### Inspeccionar y experimentar

En ambas rutas, `state list` enumera las direcciones administradas. `show` permite comparar los atributos guardados con lo que acabas de observar. Repite `plan` sin editar nada. Si el recurso coincide, se esperan cero cambios. Esto ilustra la idempotencia.

```bash
tofu state list
tofu show
tofu plan
```

**Solo en local**, comprueba que no exista un archivo personal de variables y copia el ejemplo sin sobrescribir. Se carga automáticamente por su nombre. Anticipa qué pasará con el ID.

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
tofu plan
```

El proveedor sustituye el archivo para cambiar el texto. Si ves una alta y una baja sobre la misma dirección, confirma el nuevo plan de `apply` y compara el ID con el primero. `cat` debe mostrar «Segunda versión».

```bash
tofu apply
tofu output
cat "$archivo"
```

### Destruir y comprobar

En ambas rutas, `destroy` propone retirar los recursos del estado actual. Revisa el nombre o la ruta y confirma con `yes`. La lista posterior debe quedar vacía.

```bash
tofu destroy
tofu state list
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

## 7. Comparación e integración con Git

Compara los dos planes. En Docker cambian el nombre y el puerto para evitar colisiones. En local la misma ruta relativa se resuelve en dos carpetas distintas. El mismo contenido puede generar el mismo identificador de archivo. Eso no implica compartir estado. Antes de migrar un proyecto real revisa versiones, proveedores y compatibilidad del estado.

Regresa a la raíz. `status` distingue el árbol de trabajo (archivos actuales) del área de preparación (próxima instantánea). `log` muestra los commits y `remote` identifica el destino. En un clon público basta con esta inspección.

```bash
cd "$RAIZ"
git status
git log --oneline
git remote -v
```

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

Lee el [workflow](../.github/workflows/iac-validation.yml) en orden.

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

## 9. Seguridad y diagnóstico

El estado y los planes pueden contener valores confidenciales incluso si un output se oculta en pantalla. Evita mostrar estados reales. En este ejercicio solo se usan datos de prueba. En equipo conviene usar almacenamiento remoto con control de acceso y bloqueo para impedir escrituras simultáneas. Aquí cada carpeta usa estado local. Las acciones externas ejecutan código con los permisos del job. Revisa los cambios de versión y considera fijar un SHA inmutable en producción.

Si falla un comando, detente y consulta el [diagnóstico por síntomas](troubleshooting.md) antes de repetirlo.

## 10. Reto y conclusiones

En una copia limpia de Terraform cambia una sola entrada. En Docker copia el ejemplo a `terraform.tfvars` y comprueba que el puerto 18090 está libre. En local cambia el título del ejemplo y úsalo como `terraform.tfvars`. Predice el resultado, ejecuta el ciclo de la sección 5 y registra la diferencia entre el primer plan y el que sigue a la creación. Omite la segunda copia del ejemplo. Termina con limpieza verificada. Como prueba negativa, intenta planificar con puerto 70000 o directorio `../otra` y explica por qué debe fallar antes de aplicar.

La configuración permite revisar la intención. El plan explica el cambio propuesto y la observación independiente confirma su efecto. La evidencia de cierre reúne un estado vacío y la desaparición del recurso.

Consulta las [referencias oficiales](references.md) y el [registro de pruebas](EXECUTION-LOG.md).
