# Servicios

Cada servicio vive en **su propio repositorio de GitHub** y se desarrolla, prueba y despliega por separado (ADR-0014). Esta carpeta está vacía en el repositorio sombrilla: `make start` (o `make clonar`) clona aquí los seis repositorios.

| Servicio | Tecnología | Repositorio |
|----------|------------|-------------|
| `api-bff` | Node.js + Express | https://github.com/SAMBER2213/api-bff |
| `ms-usuarios` | Node.js + Express | https://github.com/SAMBER2213/ms-usuarios |
| `ms-incidencias` | Node.js + Express | https://github.com/SAMBER2213/ms-incidencias |
| `ms-proveedores` | Python + FastAPI | https://github.com/SAMBER2213/ms-proveedores |
| `ms-finanzas` | Python + FastAPI | https://github.com/SAMBER2213/ms-finanzas |
| `ms-comunicaciones` | Python + FastAPI | https://github.com/SAMBER2213/ms-comunicaciones |

Reglas comunes:

- Cada microservicio es dueño de sus datos; ningún otro servicio accede a su base de datos.
- Los microservicios no se llaman entre sí; la coordinación está en `api-bff`.
- Cada repositorio trae su `docker-compose.yml` (el servicio y su base de datos), su `openapi.yaml` y sus pruebas, así que puede probarse solo.
- Esta carpeta se ignora en Git para no mezclar los cambios de los servicios con los de la sombrilla.
