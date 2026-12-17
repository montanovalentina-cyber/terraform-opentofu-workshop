# Diagnóstico por síntomas

| Síntoma | Comprobación y respuesta |
|---|---|
| Solo aparece Docker Client | Ejecuta `docker version` y `docker info`. Si no hay servidor disponible, elige `local` antes de aplicar. |
| Permiso denegado en el socket | Evita cambiar permisos o elevar privilegios. Usa la ruta de archivos. Si ya hay recursos solicita acceso al entorno original para limpiarlos. |
| Puerto ocupado o nombre repetido | Consulta `ss -ltn` y `docker ps -a`. Conserva los servicios ajenos. Copia el ejemplo a un `terraform.tfvars` nuevo con un puerto libre y un nombre propio. Revisa otro plan. |
| Falla la descarga en init | Comprueba conectividad HTTPS y DNS del registro indicado. Reintenta `init` en la misma carpeta. Ante checksum incorrecto verifica versión y plataforma con el responsable del bloqueo. Mantén la verificación activa. |
| Versión incompatible | Revisa `command -v terraform`, `command -v tofu` y `versions.tf`. Repite la exportación de PATH en la nueva terminal. |
| HCL inválido | Lee archivo y línea del primer diagnóstico. Revisa comillas, llaves y referencias. Repite `fmt` y `validate`. |
| Estado bloqueado o desactualizado | Busca otra operación activa y espera su cierre. Confirma directorio y recurso real con `state list` y `plan`. Conserva el estado y no fuerces el desbloqueo. |
| CLI equivocada | Desde la raíz entra en la carpeta correspondiente. No compartas el estado ni copies un bloqueo entre herramientas. |
| Expiró Killercoda | Abre otra sesión, vuelve a clonar e instala las CLI. Recupera únicamente fuentes versionados. Comprueba qué entorno sigue activo antes de recrear. |
| Git rechaza el push | Revisa `git remote -v` y `gh api user --jq .login` en el equipo de confianza. Usa el acceso oficial de la cuenta autorizada y comprueba permiso de workflow. Nunca incluyas tokens en la URL. |
| Actions en rojo | Selecciona el commit y la carpeta que falló. Lee el primer paso rojo, reproduce el validador de esa herramienta y corrige el origen. Confirma el nuevo run. |
| El HTML sigue en el disco | Verifica la ruta guardada y si el estado todavía enumera `local_file.page`. Los directorios padre vacíos se retiran con `rmdir`. |
