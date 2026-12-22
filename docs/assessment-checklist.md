# Verificación del despliegue

Los valores corresponden a las configuraciones de [Terraform](../terraform/lab) y [OpenTofu](../opentofu/lab). Los ID cambian entre ejecuciones.

| Etapa | Comprobación | Resultado esperado |
|---|---|---|
| Acceso a Docker | `docker version` | Aparecen cliente y servidor |
| Validación de entradas | `terraform plan -var=host_port=70000` | Se rechaza el valor antes de crear recursos |
| Plan inicial | `terraform plan` | Dos altas, imagen y contenedor |
| Primera consulta | `curl -fsS http://127.0.0.1:18080` | Página de bienvenida de Nginx |
| Segundo plan sin editar | `terraform plan` | Sin cambios |
| Cambio a 18090 | Activar el ejemplo y revisar el plan | Una creación y una destrucción |
| Reemplazo | Comparar `container_id` y el campo `.Image` de Docker | Otro contenedor con la misma imagen |
| Acceso después del cambio | Consultar 18090 y 18080 | El primero responde y el anterior deja de aceptar conexiones |
| Limpieza de Terraform | `terraform state list` después de destruir | Sin direcciones registradas |
| Segunda implementación | `tofu output` y consulta HTTP en 18081 | Contenedor propio y respuesta 200 |
| Limpieza de OpenTofu | `tofu state list` y `docker ps -a --filter name=iac-` | Sin recursos gestionados ni contenedores del taller |
| Integración continua | [Flujo de validación](../.github/workflows/iac-validation.yml) | Cuatro trabajos de formato, inicialización y validación |

[Procedimiento](workshop-guide.md) · [Resultados obtenidos](EXECUTION-LOG.md) · [Diagnóstico](troubleshooting.md)
