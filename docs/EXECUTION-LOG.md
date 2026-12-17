# Registro técnico · 16 de diciembre de 2026 (Colombia)

## Entorno y alcance

- [x] Espacio inicial sin commits. Git 2.54.0. Repositorio independiente con identidad genérica del taller.
- [x] Nombre público acordado, `montanovalentina-cyber/terraform-opentofu-workshop`. Perfil público localizado. La sesión inicial correspondía a otra cuenta.
- [x] Escenario Ubuntu 24.04 localizado en Killercoda. La interfaz pidió iniciar sesión antes de mostrar la terminal.
- [ ] Probar en Killercoda el clon, `docker version`, `docker info`, la vista previa, curl y ambos ciclos desde una sesión nueva. El acceso a Docker en ese escenario sigue sin confirmar.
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

La imagen `nginx:1.30-alpine` permanece en caché. Tras mover el bloqueo de Linux al Mac, Terraform detectó una discrepancia de checksum con el plugin en caché. Se reinicializó la carpeta y se ejecutó `providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64` con cada CLI en sus dos carpetas. Se repitió el ciclo Docker completo con éxito. Verificar sumas no equivale a ejecutar en AMD64.

- [x] Segunda copia limpia en Ubuntu. Se probaron los bloques de instalación y ciclo local de la guía con confirmaciones por entrada estándar. El primer ensayo del validador omitió volver a la raíz. Al ejecutarlo desde la raíz, como indica la guía, las cuatro configuraciones pasaron.
- [x] Pruebas negativas con `plan -var=directory=../otra` en local y `plan -var=host_port=70000` en lab. Ambas CLI rechazaron ambas entradas.
- [x] `actionlint` 1.7.12 sin diagnósticos y ambos scripts de validación ejecutados en Linux. El workflow solo lee contenido.
- [x] Guía, comandos, guion, referencias, evaluación y defensa preparados.
- [ ] Autenticación de la cuenta autorizada, publicación y verificación de los cuatro resultados en GitHub Actions.
- [ ] Ensayo personal, grabación y entrega académica.
