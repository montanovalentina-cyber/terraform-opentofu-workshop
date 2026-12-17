# Preguntas para la sustentación

Responde primero sin leer y señala un archivo o una observación que respalde tu explicación.

1. **¿Qué es IaC?** Describir recursos en archivos que una herramienta interpreta para gestionarlos.
2. **¿Qué gana un equipo?** Puede comparar cambios, revisar propuestas y reproducir un entorno sin depender de la memoria de quien lo configuró.
3. **¿Declarativo o imperativo?** Declarar el puerto describe el resultado. Ejecutar una secuencia para abrirlo describe el procedimiento.
4. **¿Qué es Terraform?** La herramienta de HashiCorp que calcula y ejecuta cambios mediante proveedores.
5. **¿Qué es OpenTofu?** Una bifurcación abierta de Terraform con desarrollo independiente y amplia compatibilidad con HCL.
6. **¿Qué hace un proveedor?** Implementa operaciones sobre una API o sobre el sistema de archivos.
7. **¿Qué es un recurso?** Una instancia administrada, como el contenedor identificado por `docker_container.web`.
8. **¿Para qué sirven las variables?** Permiten cambiar entradas y validar sus límites sin duplicar la definición.
9. **¿Qué es un output?** Un resultado expuesto por la configuración, como la URL que consume curl.
10. **¿Qué guarda el estado?** Relaciones entre direcciones y recursos, identificadores y atributos conocidos.
11. **¿Por qué se excluye de Git?** Puede revelar datos privados y generar conflictos al actualizarlo en paralelo.
12. **¿Qué hace init?** Prepara el directorio y selecciona e instala dependencias respetando el bloqueo.
13. **¿Qué verifica validate?** La coherencia de la configuración con los esquemas. La disponibilidad del puerto requiere otra prueba.
14. **¿Plan o apply?** El primero anticipa operaciones. El segundo vuelve a planear y, con aprobación, las ejecuta.
15. **¿Qué retira destroy?** Los recursos administrados por ese estado. La imagen local se conserva porque así se configuró.
16. **¿Por qué separar carpetas?** Evita que dos herramientas escriban el mismo estado y permite comparar bloqueos independientes.
17. **¿Qué aporta Docker?** Ejecuta Nginx y mapea un puerto para observar el resultado por HTTP. En la variante local solo se genera HTML.
18. **¿Qué registra Git?** Versiones de código, documentación y bloqueos de proveedores que se pueden revisar.
19. **¿Qué automatiza Actions?** Formato, inicialización y validación de ambas variantes con cada CLI.
20. **¿Por qué la CI evita aplicar?** Un cambio propuesto podría crear o eliminar recursos sin revisión humana.
21. **¿Qué ocurre si vence la sesión?** Puede perderse el disco temporal. Hay que reconstruir desde el repositorio y verificar qué recursos sobreviven.
22. **¿Qué cambiaría en la nube?** Proveedor, recursos, identidad de permisos mínimos, control de costes y almacenamiento seguro del estado.
23. **¿Qué amenazas hay?** Secretos en planes, dependencias alteradas y operaciones destructivas. Se reducen con exclusiones, sumas verificadas, accesos limitados y revisión del plan.
