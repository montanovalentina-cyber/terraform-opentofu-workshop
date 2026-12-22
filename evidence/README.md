# Evidencias de ejecución

Los archivos de terminal se obtuvieron al repetir las configuraciones de [3d5b9f4](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/tree/3d5b9f4) en copias aisladas. Cada PNG es una captura de la transcripción en un visor de terminal. El enlace de texto permite leer la misma salida con un lector de pantalla o buscar un identificador.

| Entorno | Operaciones |
|---|---|
| Ubuntu 24.04.5 ARM64 en contenedor | Instalación en Linux, recursos de archivo, cambio de título y recuperación |
| macOS ARM64 con Docker Desktop y motor Linux | Contenedores, cambio de puertos y peticiones HTTP |
| GitHub CLI | Consulta de los trabajos de la [ejecución 51174630287](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/51174630287) |

En las pruebas automatizadas se filtraron algunas salidas con `grep` y se empleó aprobación automática únicamente en copias de prueba sin recursos ajenos. Para reproducir el procedimiento interactivo utiliza la [guía](../README.md) y revisa el plan completo. Los errores de entrada inválida y conexión a un puerto retirado son parte del experimento.

| Prueba | Imagen | Salida |
|---|---|---|
| Ubuntu ARM64 y versiones instaladas para el laboratorio de archivos. | [Figura 1](terminal/01.png) | [Texto](terminal/01.txt) |
| Directorio de Terraform, proveedor instalado y validación correcta. | [Figura 2](terminal/terraform-init.png) | [Texto](terminal/terraform-init.txt) |
| El valor 70000 se rechaza. Con las entradas predeterminadas se crean dos recursos. | [Figura 3](terminal/terraform-alta.png) | [Texto](terminal/terraform-alta.txt) |
| El ID b7173eed6cab coincide entre Docker y el estado. Nginx responde HTTP 200. | [Figura 4](terminal/terraform-http.png) | [Texto](terminal/terraform-http.txt) |
| La acción de reemplazo cambia el ID a 277e405bda86 y la publicación a 18090. | [Figura 5](terminal/terraform-port.png) | [Texto](terminal/terraform-port.txt) |
| El puerto anterior deja de responder. Tras la retirada también se cierra 18090 y se conserva la imagen. | [Figura 6](terminal/terraform-fin.png) | [Texto](terminal/terraform-fin.txt) |
| OpenTofu resuelve el proveedor a través de su propio registro. | [Figura 7](terminal/opentofu-init.png) | [Texto](terminal/opentofu-init.txt) |
| El segundo contenedor se crea con el ID abreviado 38ca48c3721f. | [Figura 8](terminal/opentofu-alta.png) | [Texto](terminal/opentofu-alta.txt) |
| La publicación 18081 dirige la consulta al puerto 80. El plan posterior queda sin cambios. | [Figura 9](terminal/opentofu-http.png) | [Texto](terminal/opentofu-http.txt) |
| Prueba adicional de reemplazo en OpenTofu con el puerto 18091. | [Figura 10](terminal/opentofu-port.png) | [Texto](terminal/opentofu-port.txt) |
| Retirada de la variante con cambio de puerto. Los dos recursos salen del estado. | [Figura 11](terminal/opentofu-fin.png) | [Texto](terminal/opentofu-fin.txt) |
| Los cuatro trabajos del commit 3d5b9f4 finalizaron correctamente. | [Figura 12](terminal/actions.png) | [Texto](terminal/actions.txt) |
| Terraform modifica el título conservando la ruta de la página. | [Figura 13](terminal/terraform-local.png) | [Texto](terminal/terraform-local.txt) |
| OpenTofu reproduce el cambio de título en su propio directorio. | [Figura 14](terminal/opentofu-local.png) | [Texto](terminal/opentofu-local.txt) |
| La recuperación restaura el ID inicial del archivo y deja el plan sin cambios. | [Figura 15](terminal/deriva.png) | [Texto](terminal/deriva.txt) |

La [bitácora](../docs/EXECUTION-LOG.md) diferencia las ejecuciones en Killercoda de las verificaciones posteriores. Cada creación recibe identificadores propios.
