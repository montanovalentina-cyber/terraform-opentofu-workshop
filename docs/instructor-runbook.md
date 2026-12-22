# Diagnóstico del cambio de puerto

Estos comandos permiten identificar el contenedor que responde después del cambio. Se ejecutan en `terraform/lab` antes de destruir los recursos de la [sección 6](workshop-guide.md#6-cambio-del-puerto-18080-al-18090).

## 1. Identificar el objeto registrado

```bash
terraform state show docker_container.web
terraform output -raw container_id
```

El identificador de la salida debe coincidir con el atributo `id` del recurso. Si falta la dirección, verifica la carpeta con `pwd` y consulta `terraform state list`.

## 2. Consultar el motor de Docker

```bash
actual=$(terraform output -raw container_id)
docker inspect -f '{{.Name}} {{.State.Status}} {{.Image}}' "$actual"
docker port "$actual" 80/tcp
```

Se espera el nombre `/iac-terraform-web`, estado `running` y una publicación en `127.0.0.1:18090`. Si aparece el 18080, revisa el valor de `terraform.tfvars` y ejecuta `terraform plan` para identificar cambios pendientes.

## 3. Comprobar el acceso

```bash
curl -i --max-time 3 http://127.0.0.1:18090/
curl -i --max-time 3 http://127.0.0.1:18080/
```

La primera petición debe devolver HTTP 200 y el HTML de Nginx. Si la segunda también responde, compara los puertos de todos los contenedores con `docker ps` y las conexiones en escucha con `ss -ltn`. Identifica al propietario antes de intervenir un servicio.

[Volver al procedimiento](workshop-guide.md#6-cambio-del-puerto-18080-al-18090) · [Comparación de identificadores](EXECUTION-LOG.md)
