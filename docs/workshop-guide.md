# Taller de Terraform y OpenTofu en Linux

Universidad del Valle · Sede Zarzal · Desarrollo de Software · Grupo DS2Z51

## 1. ¿Qué vamos a montar?

Un servidor Nginx que podamos consultar desde la terminal de Ubuntu. Primero lo vamos a crear con Terraform. Después vamos a repetir la práctica con OpenTofu en la misma máquina.

El objetivo es aprender a leer el plan antes de aceptar los cambios. Hay tres preguntas que sirven para comprobar si entendimos la práctica.

1. Si queremos un solo servidor, ¿por qué el plan muestra dos recursos?
2. Si repetimos el plan con Nginx funcionando, ¿se crea otro contenedor?
3. Si cambiamos el puerto, ¿cómo sabemos si sigue siendo el mismo contenedor?

Para responderlas vamos a comparar lo que dicen los archivos, lo que guarda cada herramienta y lo que muestra Docker. Al final revisaremos qué parte de esas pruebas se puede hacer con GitHub Actions.

## 2. Del archivo a la página web

Con Docker podríamos escribir una orden para descargar una imagen y otra para arrancar el contenedor. Esa es una forma **imperativa** de trabajar. En este taller usamos una configuración **declarativa**. Escribimos qué debe existir y dejamos que la herramienta calcule los pasos. Guardar esa descripción en archivos que se pueden revisar y volver a ejecutar es la idea de *infraestructura como código* (IaC).

Este fragmento de [main.tf](../terraform/lab/main.tf) conecta dos recursos.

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

## 3. Preparación en Linux

Se necesita Bash, acceso HTTPS a GitHub y a los registros, y un entorno desechable. Abre [Ubuntu 24.04 en Killercoda](https://killercoda.com/playgrounds/scenario/ubuntu) y accede con tu cuenta fuera de cámara. También sirve Ubuntu local. Las sesiones temporales pueden caducar. Conserva los fuentes fuera de la sesión y revisa el tiempo disponible antes de comenzar.

En el escenario probado se observaron Ubuntu 24.04.5 LTS x86_64, Docker 29.1.3 y un contador inicial de 60 minutos. Conviene clonar al empezar y guardar las observaciones antes de que se cierre la sesión.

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

Si ya clonaste el repositorio desde el README, sigue en el párrafo «Guarda la raíz». De lo contrario, descarga el proyecto y entra en su carpeta. Si usas el paquete ZIP, extrae su contenido y abre la terminal en la carpeta del README en lugar de ejecutar estas dos líneas. El ZIP permite ejecutar IaC, pero carece del historial Git.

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

**Resultado esperado en una copia limpia.** En `lab` se van a crear dos recursos, `docker_image.web` y `docker_container.web`, con `iac-terraform-web` y puerto 18080. En `local` solo se crea `local_file.page`, con destino `./generated/sitio/index.html`. Un identificador calculado puede quedar desconocido hasta crear el recurso. Si aparece un recurso que no esperabas eliminar, detente y revisa la carpeta y el estado.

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

El proveedor sustituye el archivo para cambiar el texto. Si el plan propone eliminar y volver a crear el mismo archivo, confirma el nuevo plan de `apply` y compara el ID con el primero. `cat` debe mostrar «Segunda versión».

```bash
terraform apply
terraform output
cat "$archivo"
```

**Opcional con Docker.** Si quieres probar el cambio de puerto, haz ahora el [ejercicio de la sección 10](#10-qué-pasa-si-cambia-el-puerto). Regresa aquí para limpiar.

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

## 6. Repetir la práctica con OpenTofu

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

**Con Docker**, este es el momento de repetir el [cambio de puerto](#10-qué-pasa-si-cambia-el-puerto) si quieres comparar los resultados.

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

La integración continua (CI) permite repetir las mismas comprobaciones al subir un cambio. Lee el [workflow](../.github/workflows/iac-validation.yml) en orden.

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

## 10. ¿Qué pasa si cambia el puerto?

Haz esta prueba con Nginx activo, antes de `destroy`. Si ya terminaste, vuelve a crear el servidor siguiendo la sección 5 o 6. Trabaja en una sola carpeta `lab` a la vez.

El siguiente bloque elige la herramienta según la carpeta en la que estás. Si aparece el aviso, vuelve a la carpeta correcta y repite el bloque antes de seguir.

```bash
case "$PWD" in
  "$RAIZ/terraform/lab") cli=terraform ;;
  "$RAIZ/opentofu/lab") cli=tofu ;;
  *) unset cli; echo "Revisa la carpeta antes de continuar" ;;
esac
```

Guarda la URL y el ID actuales. Consulta también el ID de la imagen que usa el contenedor. Revisa el puerto del ejemplo y comprueba que esté libre con `ss`.

```bash
anterior=$("$cli" output -raw url)
id_antes=$("$cli" output -raw container_id)
docker inspect -f '{{.Image}}' "$id_antes"
cat terraform.tfvars.example
ss -ltn
```

El ejemplo propone 18090 para Terraform o 18091 para OpenTofu. Si el puerto está libre y no tienes un `terraform.tfvars` propio en la carpeta, copia el ejemplo y pide el plan.

```bash
cp -n terraform.tfvars.example terraform.tfvars
"$cli" plan
```

Busca `external` y la marca `-/+`. ¿Qué recurso figura como reemplazo? Si solo cambia el contenedor del taller, aplica y confirma con `yes`. Compara los identificadores y prueba las dos direcciones.

```bash
"$cli" apply
id_despues=$("$cli" output -raw container_id)
url=$("$cli" output -raw url)
echo "$id_antes -> $id_despues"
docker inspect -f '{{.Image}}' "$id_despues"
curl -fsS -o /dev/null -w '%{http_code}\n' "$url"
curl --max-time 3 "$anterior"
```

La URL nueva debe devolver 200 y la anterior debe fallar. Vuelve a la sección de limpieza de tu herramienta. **Después de destruir**, guarda el ejemplo con otro nombre para que no se cargue en el próximo intento.

```bash
mv -n terraform.tfvars ensayo-puerto.tfvars
```

### Para discutir en clase

En la [prueba de cambio de puerto](EXECUTION-LOG.md) se mantuvieron el nombre y la imagen, pero cambió el ID del contenedor. Esa es la diferencia entre modificar una línea de HCL y modificar un recurso en ejecución. Si alguien estuviera usando la página en ese momento, ¿qué pasaría con su conexión?

En la ruta de archivos se puede hacer la misma comparación con el título. La ruta del HTML se conserva y el proveedor reemplaza el archivo. En ambos ejercicios conviene comparar las direcciones del plan con los ID que devuelve la herramienta.

[Fuentes consultadas](references.md) · [Solución de problemas](troubleshooting.md)
