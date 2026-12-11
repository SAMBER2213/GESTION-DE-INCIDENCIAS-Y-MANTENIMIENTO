# ADR-0014: Un repositorio por servicio y un repositorio sombrilla

- **Estado:** Aceptado
- **Fecha:** 2026-12-10

## Contexto
Cada microservicio es una unidad que se desarrolla, prueba y despliega por separado (ADR-0004) y es dueño de sus datos (ADR-0006). Con todo el código en un solo repositorio, los cambios de un servicio comparten historial, permisos y verificación automática con los demás, y no se puede probar un servicio por sí solo. Además hace falta una forma sencilla de levantar el sistema completo en un computador (ADR-0011).

## Decisión
- **Un repositorio por servicio** (seis): `api-bff`, `ms-usuarios`, `ms-incidencias`, `ms-proveedores`, `ms-finanzas` y `ms-comunicaciones`. Cada uno contiene su código, su `Dockerfile`, su `docker-compose.yml` (el servicio y su base de datos), su contrato `openapi.yaml`, sus pruebas y su verificación automática. Cada servicio se puede levantar y probar solo.
- **Un repositorio sombrilla**, `GESTION-DE-INCIDENCIAS-Y-MANTENIMIENTO`, con la documentación, el frontend, el `docker-compose.yml` raíz, Traefik (ADR-0013), el `Makefile` y los scripts. No guarda el código de los servicios: `scripts/clonar-servicios.sh` clona los seis repositorios dentro de `services/` (carpeta ignorada por Git) y el Compose construye las imágenes desde ahí.
- **Un solo comando** levanta todo: `make start` clona o actualiza los servicios y ejecuta `docker compose up -d --build`.
- El script clona la rama `main` de cada repositorio. Con la variable `RAMA` se puede probar otra rama.

## Alternativas consideradas
- **Un único repositorio con una carpeta por servicio:** es lo más simple, pero mezcla historial, permisos y verificaciones, y no permite probar ni versionar un servicio por separado.
- **Submódulos de Git:** fijan la versión exacta de cada servicio, pero obligan a conocer comandos propios de Git y es fácil dejar un submódulo desactualizado al clonar.
- **Publicar imágenes de Docker en un registro:** desacopla del todo, pero añade infraestructura que el proyecto no necesita todavía.

## Consecuencias
- (+) Cada servicio tiene su propio historial, su verificación automática y su contrato, y se puede entregar o desplegar sin tocar los demás.
- (+) Se puede probar un solo servicio (su repositorio) o el sistema completo (la sombrilla).
- (+) La sombrilla queda liviana: documentación, frontend y entorno.
- (-) Un cambio que cruza servicios necesita varios commits y varios Pull Requests, uno por repositorio.
- (-) Quien clona la sombrilla necesita acceso a internet para clonar los servicios la primera vez.
- (-) Los contratos `openapi.yaml` viven en cada servicio y también en `docs/openapi/` de la sombrilla; hay que mantenerlos iguales.
