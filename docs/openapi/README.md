# Contratos OpenAPI

Cada archivo describe con el estándar OpenAPI 3.0 los endpoints de un servicio: rutas, parámetros, cuerpos de petición, respuestas y códigos de error. Sirven como contrato entre el `api-bff` y los microservicios.

| Archivo | Servicio | Puerto local |
|---------|----------|--------------|
| [`api-bff.yaml`](api-bff.yaml) | `api-bff` (entrada pública, requiere token JWT) | 3000 |
| [`ms-usuarios.yaml`](ms-usuarios.yaml) | Identidad y Acceso | 3001 |
| [`ms-incidencias.yaml`](ms-incidencias.yaml) | Gestión de Incidencias | 3002 |
| [`ms-proveedores.yaml`](ms-proveedores.yaml) | Proveedores y Contratistas | 3003 |
| [`ms-finanzas.yaml`](ms-finanzas.yaml) | Finanzas y Presupuesto | 3004 |
| [`ms-comunicaciones.yaml`](ms-comunicaciones.yaml) | Comunicación y Avisos | 3005 |

## Dónde viven

Cada servicio también publica su contrato como `openapi.yaml` en la raíz de su repositorio (ADR-0014). Los archivos de esta carpeta son la copia consolidada en la sombrilla; ambas versiones deben mantenerse iguales.

## Cómo verlos

- En VS Code, con la extensión "OpenAPI (Swagger) Editor".
- En [editor.swagger.io](https://editor.swagger.io): pegar el contenido del archivo.

## Relación con el resto de la documentación

- Cada operación indica en `x-operacion` la Query (Q-xx) o Action (A-xx) de [`queries-actions.md`](../queries-actions.md) que implementa, con sus requerimientos funcionales.
- Los endpoints de los microservicios son internos: solo los llama el `api-bff`. Si se define `CLAVE_INTERNA`, se exige la cabecera `x-clave-interna` (ADR-0013).
- Las compensaciones de la Saga (ADR-0010) aparecen como `PUT /ordenes-servicio/{orden_id}/cancelacion` en `ms-proveedores` y `POST /incidencias/{incidencia_id}/reapertura` en `ms-incidencias`.
- Los diagramas de secuencia están en [`../diagramas/puml/`](../diagramas/puml/).

## Estado de cada operación

El campo `x-estado` de cada operación indica en qué punto está:

- **implementado:** ya existe en el código (`/ping`, `/health`, `/api/resumen`).
- **esqueleto:** existe una versión básica (listar, ver por identificador, crear) que falta completar con las reglas de negocio.
- **planificado:** está definido en el contrato y falta construirlo.

Al construir cada operación se cambia su estado a `implementado`.

## Convenciones

- Rutas en minúscula y plural, en español.
- Errores con la forma `{ "error": "mensaje", "campos": [...] }`.
- Listas con paginación por `pagina` y `limite`.
- Cada servicio expone `GET /ping` (responde) y `GET /health` (responde y tiene conexión con su base de datos).
