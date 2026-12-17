# Registro técnico · 16 de diciembre de 2026 (Colombia)

## Entorno y alcance

- [x] Espacio inicial sin commits. Git 2.54.0. Repositorio independiente con identidad genérica del taller.
- [x] Nombre público acordado, `montanovalentina-cyber/terraform-opentofu-workshop`. Perfil público localizado. La sesión inicial correspondía a otra cuenta.
- [x] Escenario Ubuntu 24.04 localizado en Killercoda. Acceso comprobado en sesión privada. La interfaz mostró 60 minutos disponibles.
- [x] En Killercoda, `grep PRETTY_NAME /etc/os-release` mostró Ubuntu 24.04.5 LTS y `uname -m` devolvió `x86_64`. Con `docker version --format 'cliente {{.Client.Version}} servidor {{.Server.Version}}'` se obtuvo `cliente 29.1.3 servidor 29.1.3`. La consulta `docker info --format '{{.OSType}} {{.ServerVersion}}'` devolvió `linux 29.1.3`. curl 8.5.0, git y unzip disponibles. `ss -ltn` sin escuchas en 18080 y 18081. Se eligió Docker para la sesión.
- [x] Clon público del commit `7df2ad8` en una nueva sesión de Killercoda. Ambas sumas SHA-256 de Linux AMD64 coincidieron. Los dos scripts de validación dieron cuatro resultados correctos.
- [x] Ubuntu 24.04.5 LTS aarch64 aislado, sin acceso al motor. `scripts/check-prerequisites.sh` detectó Git 2.43.0, curl 8.5.0 y recomendó local. ZIP de ambas CLI verificados con SHA-256.
- [x] Docker Desktop local con motor Linux. `docker version --format '{{.Server.Version}}'` devolvió `29.10.1` y `docker info --format '{{.OSType}}'` devolvió `linux`.

## Resultados observados

Terraform 1.17.3 y OpenTofu 1.13.11 se probaron por separado. Se ejecutaron `fmt -check -recursive`, `init`, `validate`, `plan`, `apply`, `output`, `state list`, `show`, otro `plan` y `destroy`. En pruebas automatizadas se confirmó programáticamente tras revisar el alcance. En la guía la decisión se toma en pantalla.

| Prueba | Terraform | OpenTofu |
|---|---|---|
| Ubuntu, HTML inicial | 1 alta, título Mi primer recurso | 1 alta, mismo título |
| Segundo plan sin editar | Sin cambios | Sin cambios |
| Cambiar título con el ejemplo | 1 alta y 1 baja, Segunda versión | 1 alta y 1 baja, Segunda versión |
| Limpieza del HTML | 1 baja, archivo ausente y estado vacío | 1 baja, archivo ausente y estado vacío |
| Docker desde macOS | 2 altas, `iac-terraform-web` en 18080 | 2 altas, `iac-opentofu-web` en 18081 |
| `curl -fsS "$url"` y segundo plan | `<title>Welcome to nginx!</title>` y sin cambios | `<title>Welcome to nginx!</title>` y sin cambios |
| Limpieza de Docker | 2 bajas, estado vacío, contenedor ausente, curl 7 | 2 bajas, estado vacío, contenedor ausente, curl 7 |

La imagen `nginx:1.30-alpine` permanece en caché. Tras mover el bloqueo de Linux al Mac, Terraform detectó una discrepancia de checksum con el plugin en caché. Se reinicializó la carpeta y se ejecutó `providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64` con cada CLI en sus dos carpetas. Se repitió el ciclo Docker completo con éxito. La ejecución en AMD64 se comprobó después en Killercoda.

- [x] Segunda copia limpia en Ubuntu. Se probaron los bloques de instalación y ciclo local de la guía con confirmaciones por entrada estándar. El primer ensayo del validador omitió volver a la raíz. Al ejecutarlo desde la raíz, como indica la guía, las cuatro configuraciones pasaron.
- [x] Pruebas negativas con `plan -var=directory=../otra` en local y `plan -var=host_port=70000` en lab. Ambas CLI rechazaron ambas entradas.
- [x] `actionlint` 1.7.12 sin diagnósticos y ambos scripts de validación ejecutados en Linux. El workflow solo lee contenido.
- [x] Ensayo desde un clon local del commit `bfdf3ae` en Ubuntu ARM64. Ambos ciclos de archivos y los cuatro validadores pasaron. El árbol quedó limpio.
- [x] Guía, comandos, guion, referencias, evaluación y defensa preparados.
- [x] Cuenta y repositorio público verificados. El actor de la [ejecución verificada](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49971844365) fue `montanovalentina-cyber`. Los cuatro trabajos finalizaron con éxito.
- [ ] Ensayo personal, grabación y entrega académica.

## Ensayo en Killercoda desde GitHub

Se ejecutaron los comandos Docker de las secciones 5 y 6 de la guía. Para comparar los puertos se dejaron los dos servicios activos a la vez hasta terminar las comprobaciones. Cada CLI administró su propio estado. La guía los presenta de manera consecutiva para facilitar la grabación.

| Observación | Terraform 1.17.3 | OpenTofu 1.13.11 |
|---|---|---|
| Plan revisado y aplicación | 2 altas, 0 cambios, 0 bajas | 2 altas, 0 cambios, 0 bajas |
| Nombre e ID abreviado de Docker | `iac-terraform-web` · `f80782321a89` | `iac-opentofu-web` · `7028db1d84d0` |
| Respuesta de Nginx | 18080 · HTTP 200 | 18081 · HTTP 200 |
| Plan posterior | Sin cambios | Sin cambios |
| Destrucción | 2 bajas, estado vacío, curl 7 | 2 bajas, estado vacío, curl 7 |

Además de leer el título de Nginx, se comprobó el código HTTP desde la terminal con ambos servicios activos.

```bash
for p in 18080 18081; do
  curl -fsS -w "Puerto $p HTTP %{http_code}\\n" "http://127.0.0.1:$p" | grep -E 'title|HTTP'
done
```

El panel Traffic Port Accessor indicó que el servicio debe escuchar fuera de localhost para la vista externa. Se mantuvieron ambos puertos en loopback. Después de la limpieza, `docker ps -a --filter name=iac-` mostró solo las cabeceras y `git status -sb` mostró `## main...origin/main`.
