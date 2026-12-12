# Plan de desarrollo de la aplicación

**Proyecto:** Gestión de Incidencias y Mantenimiento
**Para quién es este documento:** Claude Code (el asistente de programación que va a construir la aplicación) y el equipo que lo supervisa.
**Dónde vive:** `docs/plan-de-desarrollo.md` del repositorio sombrilla `GESTION-DE-INCIDENCIAS-Y-MANTENIMIENTO`.
**Estado de partida:** entorno con Docker funcionando, siete repositorios creados, integración continua (CI, la verificación automática de GitHub) en verde, contratos OpenAPI escritos, y la fase 1 (inicio de sesión y usuarios) construida en la rama `feature/f1-login`, pendiente de subir.

Este plan reúne en un solo lugar el contexto, las reglas de negocio, el modelo de datos, los contratos y el orden de construcción, tomados de la documentación que ya existe en `docs/`. Cuando este plan y un documento fuente digan cosas distintas, se aplica la regla de la sección 4 (decisiones tomadas) y se corrige el documento fuente en el mismo Pull Request (PR, solicitud de integración de cambios).

---

## 00. Cambio de alcance: sin interfaz gráfica obligatoria (tiene prioridad sobre el resto del documento)

La demostración del proyecto se hace sobre la **API (interfaz de programación de aplicaciones)**, probada con Insomnia, y mostrando las bases de datos de cada servicio. Por eso:

- **El frontend es opcional y queda al final.** No se construyen `incidencias.html`, `proveedores.html`, `avisos.html`, `finanzas.html` ni la parte visual del dashboard. Los archivos de pantallas que hay en `frontend/` están vacíos y se dejan así. Cada operación se prueba como endpoint en Insomnia; el diseño de las pantallas está en el Anexo A.
- **La demostración de cada fase es una secuencia de peticiones** en `insomnia.json` (colección de Insomnia). Cada fase agrega su carpeta de peticiones con variables de entorno (`token_admin`, `incidencia_id`), y el nombre de cada petición dice qué se prueba y qué respuesta se espera.
- **El dashboard (Q-11, Q-12, Q-13) se entrega como endpoint JSON**, sin gráficos.
- **Fotos y correos: diseño tentativo, NO se construyen ahora.** Su diseño se conserva en el Anexo A como referencia para una fase futura, pero no se programa. El resto del plan ya describe la versión sin archivos ni correos reales:
  - **Fotos (RF de evidencia):** no hay subida de archivos. No se instala `multer` ni `python-multipart`, no hay volumen `imagenes_data` ni ruta `/api/archivos`. Los campos `foto_antes` y `foto_despues` se reciben como **texto** (un enlace o un nombre de archivo) dentro del JSON, y la regla se mantiene: para cerrar una incidencia se exigen ambos campos y el resumen de la reparación. Cierre y Saga 2 se envían como JSON normal, no como multipart.
  - **Documentos ARL y EPS del proveedor:** igual que las fotos. Se guardan como texto (enlace o nombre) con su fecha de vigencia. No hay subida ni descarga de archivos. La regla de vigencia (RF-14) sí se aplica.
  - **Correos:** no se envían correos reales ni hay código SMTP (`aiosmtplib` no se instala). `POST /notificaciones` solo **registra** el aviso en `comunicaciones_db` y en el registro del servicio (modo simulado), para mostrar quién habría recibido qué. Los avisos (A-15, Q-10) sí se guardan y se consultan.
  - **Pruebas:** no se prueban subidas ni envíos. Se prueba que el campo de texto se guarda y que la notificación queda registrada.
  - Cada punto se marca en el OpenAPI y en el README con "tentativo, no aplicado".
- **Se agrega `docs/guia-demostracion.md`:** orden de la demostración, quién explica cada servicio, la regla de negocio más importante de cada uno, y cómo mostrar la base de datos (comandos de `mongosh` para listar colecciones y documentos de cada `*_db`). Cada integrante debe poder mostrar la base de su propio servicio.
- **Reglas que conviene explicar con claridad en la demostración:** la orquestación en el BFF, la Saga 1 y la Saga 2 con su compensación, la validación de documentos vigentes del proveedor y la restricción por rol.
- **La gestión de sesión (token y roles) es un extra** que no es obligatoria, pero ya está hecha y sirve para probar permisos por rol.
- Las fases 3 y 6 pasan a ser opcionales. Prioridad: fases 2, 4 y 5, más la guía de demostración.

---

## 0. Cómo usar este documento

**Orden de lectura obligatorio antes de escribir código:**

1. Este plan, secciones 1 a 4.
2. La sección de la fase que se va a construir (sección 9) y la ficha del servicio que toca (sección 6).
3. Las fuentes que cita cada regla: `docs/queries-actions.md`, `docs/requerimientos/`, `docs/EventStorming/event-storming.md`, `docs/adr/`, `docs/openapi/` y `docs/diagramas/puml/`.

**Forma de trabajo:**

- Se construye **una fase a la vez** (sección 9), en el orden indicado. No se adelantan operaciones de fases posteriores.
- Cada fase termina con sus pruebas automáticas, el `x-estado` del OpenAPI actualizado, la documentación al día y una demostración que se puede ejecutar desde Insomnia.
- Antes de programar una fase, Claude Code propone en pocas líneas qué archivos va a crear o cambiar en cada repositorio, y espera la confirmación de la persona.
- Las personas del equipo no son expertas en estos frameworks. Todo lo que se entregue debe venir con una explicación corta de qué hace y cómo probarlo, en español sencillo.

**Glosario de siglas usadas en este plan**

| Sigla | Significado |
|-------|-------------|
| RF, RNF, RT | Requerimiento funcional, no funcional y técnico (`docs/requerimientos/`) |
| HU, JS | Historia de usuario y job story (`docs/historias-de-usuario.md`, `docs/job-stories.md`) |
| Q-xx, A-xx | Query (consulta) y Action (acción) de `docs/queries-actions.md` |
| ADR | Architecture Decision Record, registro de decisión de arquitectura (`docs/adr/`) |
| DS-xx | Diagrama de secuencia (`docs/diagramas/puml/`) |
| BFF | Backend for Frontend: `api-bff`, la capa de entrada que orquesta los servicios |
| API, REST, JSON | Interfaz de programación, estilo de servicios web por HTTP, formato de datos de texto |
| JWT | JSON Web Token: el token firmado que prueba quién es el usuario y su rol |
| CORS | Reglas del navegador para llamar a otros dominios (no se usa: el frontend sale del mismo origen) |
| ARL, EPS | Seguridad social del contratista: riesgos laborales y salud |
| SMTP | Protocolo para enviar correos |
| CI | Integración continua: la verificación automática que corre en cada PR |
| PR | Pull Request: solicitud para mezclar una rama en `main` |
| DoD | Criterio de terminado de una fase (definition of done) |
| Saga | Secuencia de pasos entre servicios con un "deshacer" (compensación) si uno falla (ADR-0010) |

---

## 1. Contexto del producto

### 1.1 Qué es

Aplicación web para gestionar de forma digital las incidencias y el mantenimiento de edificios, apartamentos y conjuntos residenciales (copropiedades). Centraliza los reportes de daños de los residentes, el trabajo de técnicos y proveedores, la comunicación con la comunidad y el control de gastos de la administración.

### 1.2 Problema que resuelve

Los daños se reportan hoy de forma informal (mensajes, llamadas, notas en portería). Se pierden reportes, no hay registro de qué se arregló, quién lo hizo y cuánto costó, la contratación de proveedores no tiene documentos ni evaluaciones, y la comunidad se entera tarde de cortes y trabajos.

### 1.3 Roles

| Rol (valor en el sistema) | Quién es | Qué puede hacer |
|---------------------------|----------|-----------------|
| `Residente` | Persona que vive en la copropiedad | Reportar incidencias, ver el estado y la evidencia de las suyas, ver avisos |
| `Tecnico` | Personal o contratista que repara | Ver las incidencias asignadas a él, ponerlas en proceso, cerrarlas con fotos del antes y el después, ver avisos |
| `Administrador` | Responsable de la gestión | Todo lo demás: asignar, usuarios, proveedores, órdenes de servicio, avisos, gastos, presupuesto, dashboard |

### 1.4 Flujo básico de una incidencia

1. El residente reporta el problema con descripción y, si quiere, enlaces o nombres de fotos. La incidencia queda `Pendiente`.
2. El sistema registra un aviso para el administrador (correo simulado).
3. El administrador asigna la incidencia a un técnico activo. Se registra el aviso para el técnico.
4. El técnico la pone `En proceso`.
5. Al terminar indica la foto del antes y la del después (texto), escribe el resumen y la marca `Solucionado`.
6. Se registran los gastos (repuestos y mano de obra) y el costo total queda en el historial.
7. El residente consulta el resultado y la evidencia.

### 1.5 Fuera de alcance en esta fase

- Mantenimiento programado (preventivo y predictivo): calendario de equipos, hojas de vida, alertas (RT-22).
- Despliegue en Render y MongoDB Atlas con servicios externos reales: se deja preparado pero **no es parte de este plan** (ver decisión D-09). Todo corre en Docker local.
- Varias copropiedades en la misma instalación (`copropiedad_id`, hotspot H-07): se aplaza (decisión D-10).
- Réplica de lectura o broker de mensajes: no se usan (ADR-0005, ADR-0009).

---

## 2. Reglas de trabajo (no negociables)

### 2.1 Git, ramas y revisión

- Un repositorio por servicio más la sombrilla (ADR-0014). Un cambio que cruza servicios necesita **un PR por repositorio**.
- Una rama por cambio: `feature/<fase>-<tema>`, por ejemplo `feature/f2-incidencias`. No se sube directo a `main`.
- **Claude Code no hace commit ni push por su cuenta.** Prepara los cambios, muestra el mensaje de commit propuesto y espera la aprobación de la persona, que sube los cambios con sus propias credenciales.
- Los mensajes de commit son en español, en imperativo, con un título corto y una lista de viñetas.
- **Orden de los PR en cada fase:** primero los servicios (`ms-*`), luego `api-bff`, al final la sombrilla. La CI de la sombrilla clona los servicios desde `main`, por eso necesitan estar mezclados antes.
- Los archivos `.github/workflows/*` no se pueden escribir con algunas herramientas de apoyo: si se cambian, se entregan como archivo aparte para copiarlos a mano.

### 2.2 Estilo del código y de los textos

- **Nombres en español** y en `snake_case` para campos, variables y rutas (RNF-14). Excepciones: palabras propias del lenguaje o de las librerías.
- Código organizado por capas (RT-09, RNF-14): modelos, controladores, rutas, middlewares y servicios. La referencia del patrón es `ms-usuarios` (ver 2.4).
- Comentarios breves en español que expliquen el porqué, no el qué.
- **Textos escritos para personas** (README, documentación, mensajes de la interfaz, explicaciones): sin rayas largas (la raya larga que separa frases), sin el punto medio como separador, y cada sigla con su significado entre paréntesis la primera vez que aparece en un documento.
- **El contenido de los repositorios** se describe como microservicios desde el inicio, sin referencias externas a su origen académico ni a otras arquitecturas previas.

### 2.3 Seguridad (RNF-03 a RNF-08)

- Contraseñas con bcrypt (se usa `bcryptjs`), nunca en texto plano ni en respuestas ni en registros (logs).
- Todo dato que llega del cliente se valida en el servidor (RNF-08): tipos, rangos, listas permitidas, tamaños.
- Credenciales, claves y cadenas de conexión solo en variables de entorno. Nunca en el repositorio. Cada servicio mantiene su `.env.example` actualizado (RNF-06).
- `api-bff` verifica el JWT y el rol en **todas** las rutas salvo `/api/ping`, `/api/health` y `/api/auth/login`.
- No hay subida de archivos (sección 00): las fotos y los documentos son campos de texto y se validan como texto.
- No se borran registros históricos: se desactivan, se marcan como no vigentes o se versionan (RNF-17).

### 2.4 Código de referencia ya hecho

La fase 1 dejó el patrón que los demás servicios deben seguir:

- **Servicios Node** (`ms-usuarios`): `server.js` solo arranca; `src/app.js` define las rutas y reglas y **recibe el repositorio por parámetro**; `src/repositorio-mongo.js` es lo único que toca Mongoose; `src/validaciones.js` y `src/seguridad.js` son funciones puras; `test/*.test.js` usa `node:test` con un repositorio en memoria, así que las pruebas no necesitan MongoDB. `npm test` = `node --check server.js && node --test test/<archivo>.test.js`.
- **`api-bff`**: `src/app.js` recibe `servicios`, `jwtSecret`, `claveInterna`; `src/auth.js` tiene `autenticar` y `requiereRol`; las pruebas levantan un servidor HTTP falso que hace de microservicio (`test/auth.test.js`).
- **Servicios Python** (`ms-proveedores`, `ms-finanzas`, `ms-comunicaciones`): `main.py` con FastAPI, Motor, tarea en segundo plano que espera a MongoDB y carga `seed.json` si la colección está vacía, función `crear_cliente()` que las pruebas sustituyen por `mongomock-motor`, `pytest` con `tests/test_api.py`. Dependencias fijadas: `fastapi==0.115.0`, `uvicorn[standard]==0.30.6`, `motor==3.5.1`, `pymongo==4.8.0` (la versión de pymongo está fijada a propósito: otra rompe a motor), y en desarrollo `pytest==8.3.2`, `httpx==0.27.2`, `mongomock-motor==0.0.34`.
- `scripts/probar.sh` (sombrilla): prueba por el proxy, ya con inicio de sesión y permisos. Se amplía en cada fase.

### 2.5 Verificación antes de entregar cualquier cambio

1. `npm test` (Node) o `pytest -q` (Python) pasan en cada servicio tocado.
2. `docker compose config -q` valida el compose.
3. Si hay Docker disponible: `make start` y `make probar` pasan, y la carpeta de la fase en `insomnia.json` responde lo esperado con los tres roles de demostración. Si no hay Docker en el entorno de Claude Code, se dice explícitamente y se deja el paso a la persona (no se afirma que funcionó).
4. El OpenAPI de cada servicio tocado refleja lo construido (`x-estado: implementado`) y la copia en `docs/openapi/` de la sombrilla es idéntica a la del repositorio del servicio.
5. La documentación afectada está actualizada (ver sección 11).

---

## 3. Arquitectura y convenciones transversales

### 3.1 Servicios

| Servicio | Repositorio | Stack | Puerto interno | Base de datos | Responsabilidad |
|----------|-------------|-------|----------------|---------------|-----------------|
| `api-bff` | `SAMBER2213/api-bff` | Node 20 + Express | 3000 | Ninguna | Entrada única, JWT y roles, orquestación (Saga), composición de lecturas, sirve el frontend |
| `ms-usuarios` | `SAMBER2213/ms-usuarios` | Node 20 + Express + Mongoose | 3001 | `usuarios_db` | Cuentas, roles, inicio de sesión |
| `ms-incidencias` | `SAMBER2213/ms-incidencias` | Node 20 + Express + Mongoose | 3002 | `incidencias_db` | Incidencias, estados, evidencia, historial, estadísticas |
| `ms-proveedores` | `SAMBER2213/ms-proveedores` | Python 3.12 + FastAPI + Motor | 3003 | `proveedores_db` | Proveedores, documentos ARL y EPS, órdenes de servicio, calificaciones |
| `ms-finanzas` | `SAMBER2213/ms-finanzas` | Python 3.12 + FastAPI + Motor | 3004 | `finanzas_db` | Gastos y presupuesto anual |
| `ms-comunicaciones` | `SAMBER2213/ms-comunicaciones` | Python 3.12 + FastAPI + Motor | 3005 | `comunicaciones_db` | Avisos y notificaciones por correo |
| Sombrilla | `SAMBER2213/GESTION-DE-INCIDENCIAS-Y-MANTENIMIENTO` | HTML, CSS y JavaScript sin frameworks | n/a | n/a | Documentación, frontend, compose raíz, Traefik, Makefile, scripts |

Una sola instancia de MongoDB (contenedor `mongo`) con una base lógica por servicio. Traefik v3.6 es el único que publica puertos: `9080` (todo) y `8081` (panel). `/ms-<nombre>/...` va al servicio (sin el prefijo) y todo lo demás va a `api-bff`. Estas rutas `/ms-*` son solo de desarrollo (ADR-0013).

### 3.2 Reglas de arquitectura (RT-24 a RT-26)

1. Cada servicio es dueño de sus datos. Nadie más lee ni escribe su base.
2. **Los microservicios no se llaman entre sí.** Solo `api-bff` llama a los servicios.
3. Entre servicios las referencias son identificadores (`usuario_id`, `incidencia_id`, `proveedor_id`, `orden_id`), sin `populate` ni uniones. Se guardan copias de nombres cuando conviene para registros históricos (ADR-0007).
4. `api-bff` no tiene base de datos ni reglas de negocio. Las reglas viven en el servicio dueño del dato. El BFF valida permisos por rol, valida que las referencias existan antes de escribir, orquesta y compone.
5. Operaciones que tocan dos servicios: Saga orquestada con compensaciones idempotentes (ADR-0010). Notificaciones: sin bloqueo, sin compensación.

### 3.3 Convenciones de la API

| Tema | Convención |
|------|------------|
| Formato | JSON, UTF-8, en todas las peticiones (no hay `multipart/form-data`) |
| Nombres | Campos en `snake_case` en español. Rutas en minúscula, plural |
| Identificadores públicos | Cada entidad se expone como `<entidad>_id` (texto con el `ObjectId` de MongoDB). **Nunca se expone `_id`**. Las respuestas actuales de los esqueletos Python que devuelven `_id` se corrigen |
| Fechas | Texto ISO 8601 en UTC en las respuestas. Los campos de fecha de calendario (`fecha_inicio`, `fecha_vencimiento`, `fecha`) aceptan `AAAA-MM-DD` |
| Dinero | Número en pesos colombianos sin decimales obligatorios (`monto`). Mayor que cero |
| Errores | `{ "error": "mensaje", "campos": ["campo1"] }` (`campos` solo si aplica) |
| Códigos | `200` lectura o cambio ok, `201` creado, `400` datos inválidos, `401` sin sesión o token inválido o vencido, `403` rol sin permiso o recurso ajeno, `404` no existe, `409` conflicto con el estado actual o duplicado, `422` regla de negocio incumplida (el BFF lo usa para técnico no válido y documentos no vigentes), `502` un servicio no responde bien, `503` base de datos no lista |
| Listas | `pagina` (desde 1, por defecto 1) y `limite` (por defecto 20, máximo 100). El servicio devuelve el arreglo y el total en la cabecera `X-Total-Count`. El BFF responde `{ "datos": [...], "total_resultados": n, "pagina": p, "limite": l }` (decisión D-07) |
| Salud | Todo servicio: `GET /ping` y `GET /health` (503 si falla la base). El BFF: `/api/ping`, `/api/health` |
| Clave interna | Si existe `CLAVE_INTERNA`, el servicio exige `x-clave-interna` salvo en `/ping`, `/health`, `/docs`, `/redoc`, `/openapi.json` |

### 3.4 Identidad del usuario que llega a los servicios (decisión D-03)

El token JWT lo verifica solo `api-bff`. Los servicios no verifican tokens: confían en el BFF (protegido por `CLAVE_INTERNA`). Para las reglas de pertenencia ("solo el técnico asignado", "solo el residente que reportó") el BFF agrega a **toda** llamada a un servicio estas cabeceras, tomadas del token y nunca del cliente:

| Cabecera | Contenido |
|----------|-----------|
| `x-usuario-id` | `usuario_id` del token (`sub`) |
| `x-usuario-rol` | `rol` del token |
| `x-usuario-nombre` | `nombre` del token (en texto codificado con `encodeURIComponent`) |

Los servicios usan esas cabeceras para `reportado_por`, `registrado_por`, `publicado_por`, `emitida_por`, `definido_por` y para el historial de estados. Contenido del JWT: `sub`, `rol`, `nombre`, `iat`, `exp` (8 horas).

### 3.5 Valores permitidos (decisión D-01)

Los valores se guardan **sin tildes** para evitar problemas de comparación. La interfaz muestra las etiquetas con tildes.

| Campo | Valores guardados | Etiqueta en pantalla |
|-------|-------------------|----------------------|
| `rol` | `Residente`, `Tecnico`, `Administrador` | Residente, Técnico, Administrador |
| `estado` (incidencia) | `Pendiente`, `En proceso`, `Solucionado` | igual |
| `tipo` (incidencia) | `electrica`, `plomeria`, `ascensor`, `otra` | Eléctrica, Plomería, Ascensor, Otra |
| `prioridad` | `Alta`, `Media`, `Baja` | igual |
| `concepto` (gasto) | `repuestos`, `mano_de_obra` | Repuestos, Mano de obra |
| `tipo_documento` | `ARL`, `EPS` | igual |
| `estado` (orden de servicio) | `Vigente`, `Cancelada` | Vigente, Cancelada |
| `tipo` (notificación) | `nueva_incidencia`, `incidencia_asignada`, `aviso` | no se muestra |
| `estado` (notificación) | `enviada`, `fallida` | no se muestra |

### 3.6 Fotos y documentos (decisión D-04)

Son campos de **texto** (un enlace o un nombre de archivo, máximo 500 caracteres) dentro del JSON. No se suben, guardan ni descargan archivos. El diseño con archivos está en el Anexo A (tentativo, no aplicado).

### 3.7 Correos (decisión D-04)

No se envían correos ni hay código SMTP (protocolo de envío de correo). `ms-comunicaciones` trabaja solo en **modo simulado**: escribe el correo completo en el registro del servicio (visible con `make logs`) y guarda la notificación con `modo: "simulado"` y `estado: "enviada"`. Esto permite demostrar RF-03, RF-05 y RF-18 sin cuentas reales. El envío real está en el Anexo A.

### 3.8 Variables de entorno por servicio

| Servicio | Variables |
|----------|-----------|
| Todos | `PORT`, `CLAVE_INTERNA` (opcional) |
| `api-bff` | `JWT_SECRET`, `URL_MS_USUARIOS`, `URL_MS_INCIDENCIAS`, `URL_MS_PROVEEDORES`, `URL_MS_FINANZAS`, `URL_MS_COMUNICACIONES`, `TIEMPO_ESPERA_MS` (por defecto 5000) |
| `ms-usuarios` | `MONGODB_URI`, `JWT_SECRET`, `JWT_EXPIRA` (por defecto `8h`) |
| `ms-incidencias` | `MONGODB_URI` |
| `ms-proveedores` | `MONGODB_URI` |
| `ms-finanzas` | `MONGODB_URI` |
| `ms-comunicaciones` | `MONGODB_URI` |

`JWT_SECRET` tiene un valor de desarrollo si no se define (`secreto-de-desarrollo-cambiar`) y el servicio escribe un aviso. Cada variable nueva entra en el `.env.example` del servicio y en el `docker-compose.yml` raíz.

---

## 4. Decisiones tomadas para cerrar ambigüedades

La documentación deja varias preguntas abiertas (los "hotspots" del Event Storming) y algunos detalles que chocan entre sí. Estas son las decisiones por defecto para construir. Cada una indica qué documento hay que corregir. Si el equipo decide otra cosa, se cambia aquí primero.

| ID | Decisión | Documentos a ajustar |
|----|----------|----------------------|
| D-01 | Valores sin tildes en datos y contratos (`Tecnico`, `electrica`, `plomeria`). La interfaz muestra las tildes. Ya es así en `ms-usuarios` y en los OpenAPI | `queries-actions.md` (sección 2), `event-storming.md` (modelo de datos) |
| D-02 | Los identificadores públicos son `<entidad>_id`, nunca `_id` | OpenAPI ya lo dice; corregir los esqueletos Python |
| D-03 | El BFF verifica el JWT y pasa la identidad por las cabeceras `x-usuario-*` | Agregar a `docs/adr/0005` una nota de consecuencia, y a los README de los servicios |
| D-04 | Fotos y documentos se reciben como texto; los correos son siempre simulados. Archivos y correo real quedan en el Anexo A, tentativo, no aplicado | `requerimientos/tecnicos.md` (RT-15, RT-16: "tentativo, no aplicado") |
| D-05 | **El cierre de una incidencia (A-09) acepta `gastos` opcionales** (repuestos y mano de obra usados), que el BFF registra en `ms-finanzas` con `registrado_por` = el técnico. Es una excepción acotada a H-04, necesaria porque el diagrama DS-05 prevé el gasto dentro del cierre y es lo que activa la Saga 2. El administrador sigue pudiendo registrar gastos sueltos (A-16) | `queries-actions.md` (A-09: input opcional `gastos[]`), `event-storming.md` (H-04), `docs/openapi/api-bff.yaml` y `ms-incidencias.yaml` si cambia algún campo. **Requiere confirmación del equipo antes de la fase 5** |
| D-06 | Asignar (A-07) **no cambia el estado**: la incidencia sigue `Pendiente` hasta que el técnico la pone `En proceso`. Se puede reasignar mientras no esté `Solucionado` (H-03) y cada cambio queda en el historial. El cuerpo de `PUT /incidencias/{id}/asignacion` acepta `tecnico_id` y `tecnico_nombre` (copia), y/o `orden_id` y `proveedor_id`. Debe venir al menos `tecnico_id` u `orden_id` | `adr/0010` (donde dice "actualizar a *Asignada*": no existe ese estado), `docs/openapi/ms-incidencias.yaml` (quitar `required: tecnico_id`, agregar `tecnico_nombre`) |
| D-07 | Listas paginadas: el servicio responde el arreglo y `X-Total-Count`. El BFF las entrega como `{ datos, total_resultados, pagina, limite }` | `docs/openapi/api-bff.yaml` |
| D-08 | `zona` = texto antes de la primera coma de `ubicacion`, sin espacios sobrantes (`"Torre A, piso 3"` da `Torre A`). Se guarda derivada al crear. Las estadísticas por ubicación (Q-11) y la comparación entre zonas (Q-12) usan `zona`. La interfaz pide la ubicación con el formato "Zona, detalle" y ofrece una lista de zonas frecuentes | `event-storming.md` (campo `zona`), OpenAPI de `ms-incidencias` (esquema `Incidencia`) |
| D-09 | Render, MongoDB Atlas, Cloudinary y SMTP real quedan **fuera de este plan**. Todo se demuestra en Docker local. El diseño no lo impide (Anexo A) | Ninguno |
| D-10 | No se implementa `copropiedad_id` (H-07). El sistema atiende una sola copropiedad. Se documenta como decisión aplazada | `event-storming.md` (H-07), RNF-18 con nota |
| D-11 | Una incidencia `Solucionado` no se reabre por una persona (H-09). `POST /incidencias/{id}/reapertura` existe **solo como compensación de la Saga 2** y lo llama únicamente el BFF | `event-storming.md` (H-09 con la excepción) |
| D-12 | Calificaciones: tres puntajes enteros de 1 a 5. `calificacion_promedio` = promedio de los promedios de cada calificación (cada una = media de sus tres puntajes), con dos decimales. Si se indica `orden_servicio_id`, debe ser una orden de ese proveedor y solo se permite una calificación por orden | Ninguno (regla nueva, documentarla en el README de `ms-proveedores`) |
| D-13 | Un token sigue valiendo hasta vencer (8 horas) aunque se desactive al usuario. Se acepta y se documenta en el README de `api-bff` (ya está). Mejora futura: que el BFF consulte el estado del usuario en operaciones sensibles | Ninguno |
| D-14 | Vigencia de documentos (H-05): un documento está vigente si es el último cargado de su tipo **y** su `fecha_vencimiento` es hoy o posterior. Generar una orden valida la vigencia en ese momento. Las órdenes ya emitidas no se cancelan si luego vence un documento | Ninguno (ya coincide con H-05) |
| D-15 | Los gastos pueden superar el presupuesto (H-06): `porcentaje_ejecutado` puede ser mayor a 100 | Ninguno (ya coincide) |
| D-16 | Los datos de ejemplo (`seed.json`) usan **identificadores fijos** para que los servicios queden coherentes entre sí (una incidencia de ejemplo apunta a usuarios de ejemplo reales). Ver sección 7 | Ninguno |
| D-17 | Estados de los ADR: cuando una fase implementa un ADR que figura como "Propuesto" (0005 a 0009), se cambia a "Aceptado" con la fecha | `docs/adr/` |

---

## 5. Reglas de negocio

Cada regla se implementa en el servicio indicado y se prueba con al menos un caso que la cumple y uno que la viola. Fuentes entre paréntesis.

### 5.1 Identidad y acceso (`ms-usuarios`)

| ID | Regla |
|----|-------|
| RN-01 | El correo es único (se guarda en minúscula). Intentar repetirlo da 409 (A-03, RF-27) |
| RN-02 | La contraseña inicial tiene mínimo 8 caracteres y se guarda con bcrypt. Nunca se devuelve (RNF-03) |
| RN-03 | El rol es `Residente`, `Tecnico` o `Administrador` (RF-27) |
| RN-04 | Un usuario inactivo no inicia sesión. La respuesta es la misma que con clave incorrecta (A-01, HU-22) |
| RN-05 | Desactivar no borra nada (RNF-17, A-05) |
| RN-06 | `api-bff`: un administrador no puede desactivarse ni cambiarse el rol a sí mismo |
| RN-07 | Todo menos el login exige token válido. Cada función exige su rol (RNF-04, RNF-05, RF-28) |

### 5.2 Incidencias (`ms-incidencias`)

| ID | Regla |
|----|-------|
| RN-10 | Reportar exige `titulo`, `descripcion` y `ubicacion`. `tipo` por defecto `otra` y `prioridad` por defecto `Media` si no vienen. Valores fuera de lista dan 400 (A-06, RF-01) |
| RN-11 | Longitudes: `titulo` de 3 a 120 caracteres, `descripcion` de 10 a 2000, `ubicacion` de 3 a 120 |
| RN-12 | Una incidencia nueva queda `Pendiente`, con `reportado_por` y `reportado_por_nombre` tomados de las cabeceras `x-usuario-*`, y su primera entrada de historial |
| RN-13 | `fotos_reporte` es opcional: lista de hasta 5 textos, cada uno un enlace o nombre de archivo (RF-02) |
| RN-14 | El estado solo avanza `Pendiente` a `En proceso` a `Solucionado`. No hay retroceso por una persona (D-11) |
| RN-15 | Solo se asigna a un usuario con rol `Tecnico` y activo. Esa validación la hace el BFF consultando `ms-usuarios` antes de escribir (DS-03). El servicio de incidencias solo guarda `tecnico_id` y `tecnico_nombre` |
| RN-16 | No se asigna ni reasigna una incidencia `Solucionado` (409) (A-07) |
| RN-17 | Poner en proceso (A-08): solo el técnico asignado (compara `x-usuario-id` con `tecnico_id`, si no 403). La incidencia debe estar `Pendiente` (si no 409) |
| RN-18 | Cerrar (A-09): solo el técnico asignado (403 si no). Debe estar `En proceso` (409 si no). Exige los dos campos de texto, `foto_antes` y `foto_despues`, no vacíos (400 si falta alguna) (RF-10). `resumen_reparacion` es obligatorio. Guarda `fecha_solucion` |
| RN-19 | Cada cambio (reporte, asignación, reasignación, en proceso, cierre, reapertura compensatoria) agrega una entrada **de solo agregar** al historial: `evento`, `estado_anterior`, `estado_nuevo`, `usuario_id`, `rol_actor`, `observacion`, `fecha` (ADR-0008). Nunca se edita ni se borra una entrada |
| RN-20 | La incidencia **no guarda costos**. El `costo_total` es la suma de los gastos de `ms-finanzas` y lo agrega el BFF (H-04) |
| RN-21 | Visibilidad: el residente solo ve y consulta las que reportó. El técnico solo las asignadas a él. El administrador todas (HU-24). El filtro lo impone el BFF con `reportado_por` o `tecnico_id` tomados del token |
| RN-22 | Reapertura compensatoria: pasa de `Solucionado` a `En proceso`, borra `fecha_solucion`, `foto_antes`, `foto_despues` y `resumen_reparacion`, y agrega al historial el evento `reapertura_compensatoria`. Si ya no está `Solucionado` responde 200 sin cambios (idempotente) |
| RN-23 | Historial de reparaciones (Q-05): solo incidencias `Solucionado`, filtradas por `fecha_solucion`, tipo, zona o ubicación y `responsable_id` (el `tecnico_id`) |

### 5.3 Proveedores y órdenes (`ms-proveedores`)

| ID | Regla |
|----|-------|
| RN-30 | Proveedor: `nombre`, `especialidad`, `telefono` y `correo` válidos. Nace activo, sin documentos ni calificaciones (A-10) |
| RN-31 | Desactivar un proveedor conserva sus órdenes y calificaciones (RNF-17, A-11) |
| RN-32 | Hay un documento vigente por tipo (`ARL`, `EPS`). Cargar uno nuevo del mismo tipo deja el anterior como histórico (`vigente: false`) (A-12) |
| RN-33 | `fecha_vencimiento` es obligatoria. El documento está vigente hoy si `fecha_vencimiento >= hoy` y es el último de su tipo (D-14) |
| RN-34 | `apto_para_orden` es verdadero solo si ARL y EPS están vigentes (Q-08) |
| RN-35 | **No se genera una orden para un proveedor sin ARL y EPS vigentes** (RF-14). Responde 422 indicando qué documento falta o está vencido. No se guarda nada |
| RN-36 | Una orden exige proveedor existente y activo, al menos una tarea no vacía y `fecha_programada` válida. `incidencia_id` es opcional (H-02) |
| RN-37 | La orden nace `Vigente` con su primera entrada de bitácora. `PUT /ordenes-servicio/{orden_id}/cancelacion` la pasa a `Cancelada` y es **idempotente** (ADR-0010, ADR-0008) |
| RN-38 | Calificación: ver D-12 |
| RN-39 | Ficha del proveedor (Q-07): datos, órdenes con fecha y tareas, y todas las calificaciones |

### 5.4 Finanzas (`ms-finanzas`)

| ID | Regla |
|----|-------|
| RN-40 | Un gasto exige `incidencia_id`, `concepto` (`repuestos` o `mano_de_obra`), `descripcion`, `monto` mayor que cero y `fecha` (por defecto hoy) (A-16) |
| RN-41 | `anio` se deriva de `fecha`. `registrado_por` viene de las cabeceras. Los gastos no se editan ni se borran (RNF-17), con una sola excepción: el lote de un cierre que se anuló por la Saga 2 se reemplaza al volver a cerrar (RN-46) |
| RN-42 | El BFF confirma que `incidencia_id` existe en `ms-incidencias` antes de registrar (DS-11, 404 si no) |
| RN-43 | Hay un solo presupuesto vigente por año. Redefinirlo deja el anterior con `vigente: false` (A-17) |
| RN-44 | Ejecución (Q-13): `gasto_acumulado` del año, `saldo_disponible` = presupuesto menos gasto, `porcentaje_ejecutado` = gasto dividido por presupuesto por 100 (puede pasar de 100, D-15), y `gasto_mensual` de los 12 meses. Si no hay presupuesto, esos tres campos van vacíos y se devuelve solo el gasto |
| RN-45 | Q-14 acepta `incidencia_id` o `incidencia_ids` (lista separada por comas) y devuelve `total_monto` y, con lista, `total_por_incidencia` |
| RN-46 | Los gastos del cierre de una incidencia son **un solo documento** con `_id` fijo `cierre:<incidencia_id>`. Se escribe con una sola operación (`replace_one` con `upsert`), que en MongoDB es atómica sin transacciones: se guardan todos los gastos o ninguno. Repetir el envío reemplaza ese documento y nunca duplica |

### 5.5 Comunicaciones (`ms-comunicaciones`)

| ID | Regla |
|----|-------|
| RN-50 | Aviso: `titulo`, `contenido`, `fecha_inicio` y `fecha_fin` obligatorios. `fecha_fin` no puede ser anterior a `fecha_inicio` (A-15) |
| RN-51 | Un aviso es **vigente** si hoy está entre `fecha_inicio` y `fecha_fin`, ambas incluidas. Pasada `fecha_fin` es anterior. Se calcula al consultar, no se guarda (Q-10, evento descartado E-27). Orden: del más reciente al más antiguo (HU-15) |
| RN-52 | `GET /avisos?vigencia=...` acepta vigentes, anteriores o todos; por defecto `vigentes` |
| RN-53 | `POST /notificaciones` recibe el destinatario ya resuelto (`correo`, `nombre`). No conoce usuarios ni incidencias (capa anticorrupción) |
| RN-54 | **Una notificación fallida nunca revierte la acción principal** (H-08). Se guarda con `estado: "fallida"` y el error |
| RN-55 | Cada envío se registra en `notificaciones` con tipo, referencia, total de destinatarios, estado, modo y fecha |
| RN-56 | Los correos de destinatarios no se guardan |

### 5.6 Orquestación y composición (`api-bff`)

| ID | Regla |
|----|-------|
| RN-60 | Validar antes de escribir: técnico existente, activo y con rol `Tecnico` (422 si no); incidencia existente antes de crear una orden asociada o un gasto (404 si no) |
| RN-61 | Saga 1 y Saga 2 con compensación idempotente (sección 8) |
| RN-62 | Las notificaciones se piden **después** de confirmar la acción, sin esperar y sin que su fallo cambie la respuesta |
| RN-63 | Las lecturas compuestas (costo total, historial con costo, dashboard) consultan en paralelo con `Promise.allSettled`. Si un servicio secundario falla, el campo que le toca va `null` y se avisa en `advertencias`, en lugar de fallar toda la respuesta |
| RN-64 | Toda llamada a un servicio lleva `x-clave-interna` (si existe) y las cabeceras `x-usuario-*`, con tiempo de espera de 5 segundos (configurable) |

---

## 6. Ficha de cada repositorio

**Regla general:** la forma exacta de cada petición y respuesta es la que define el `openapi.yaml` del servicio. Si hay que cambiar una forma (por una decisión de la sección 4), se cambia el OpenAPI en el mismo PR y se copia a `docs/openapi/` de la sombrilla. Los diagramas `DS-xx` mandan sobre el orden de los pasos.

Estado de partida de cada servicio (resultado del esqueleto y de la fase 1):

| Servicio | Ya existe | Falta |
|----------|-----------|-------|
| `ms-usuarios` | Todo lo de la fase 1 (login, CRUD, desactivar, bcrypt, JWT, 9 pruebas) | Nada (identificadores fijos y `X-Total-Count` incluidos) |
| `api-bff` | Auth, roles, `/api/usuarios`, `/api/resumen`, `/api/incidencias` (lectura simple), `/api/health`, 7 pruebas | Todo lo demás de la sección 6.6 |
| `ms-incidencias` | Esqueleto: lista, ver por id, crear sin validar (`server.js` único) | Todo lo de 6.2 |
| `ms-proveedores`, `ms-finanzas`, `ms-comunicaciones` | Esqueleto FastAPI: lista, ver por id, crear sin validar, 7 pruebas cada uno | Todo lo de 6.3, 6.4 y 6.5 |

### 6.1 `ms-usuarios` (Identidad y Acceso)

Cambios pendientes, pequeños:

1. `seed.json`: usar `_id` fijos (sección 7) y agregar dos usuarios más. `sembrar` del repositorio debe aceptar `_id` y no duplicar por correo.
2. `GET /usuarios`: responder `X-Total-Count` con el total que cumple los filtros (RN para D-07).
3. Mantener `GET /usuarios/{usuario_id}` devolviendo `usuario_id`, `nombre`, `correo`, `rol`, `activo`: el BFF lo usa para validar técnicos (RN-15) y obtener correos.

Pruebas a agregar: el total en la cabecera, filtro `rol` y `activo` combinados, semilla con ids fijos sin duplicar.

### 6.2 `ms-incidencias` (Gestión de Incidencias)

**Estructura a crear** (mismo patrón que `ms-usuarios`):

```
server.js                      solo arranque, conexión y carga de datos de ejemplo
src/app.js                     rutas y reglas, recibe el repositorio
src/repositorio-mongo.js       Mongoose: modelo Incidencia, consultas y agregaciones
src/validaciones.js            funciones puras (RN-10, RN-11, RN-13, zona derivada)
test/incidencias.test.js       repositorio en memoria
```

Sin dependencias nuevas.

**Endpoints** (todos internos; el BFF manda las cabeceras `x-usuario-*`):

| Método y ruta | Operación | Qué hace | Errores clave |
|---------------|-----------|----------|---------------|
| `POST /incidencias` (JSON, con `fotos_reporte` opcional) | A-06 | Valida (RN-10, RN-11, RN-13), guarda `Pendiente` con historial, calcula `zona`. Responde 201 con la incidencia | 400 datos inválidos |
| `GET /incidencias` | Q-01, Q-03, Q-04 | Filtros `estado`, `tipo`, `prioridad`, `ubicacion` (contiene, sin distinguir mayúsculas), `zona`, `reportado_por`, `tecnico_id`, `pagina`, `limite`. Orden por `fecha_reporte` descendente. Cabecera `X-Total-Count`. Sin el historial completo | 400 filtros fuera de lista |
| `GET /incidencias/{incidencia_id}` | Q-02 | Detalle completo con `historial_estados`. La autorización por pertenencia la hace el BFF | 400 id inválido, 404 |
| `PUT /incidencias/{incidencia_id}/asignacion` | A-07 | JSON con `tecnico_id` y `tecnico_nombre` y/o `orden_id` y `proveedor_id` (D-06). Guarda, fecha_asignacion, historial. No cambia el estado | 404, 409 si `Solucionado`, 400 si no viene ni técnico ni orden |
| `PATCH /incidencias/{incidencia_id}/estado` | A-08 | Solo `En proceso`, con `comentario` opcional (RN-17) | 403 no es el técnico asignado, 409 estado actual no es `Pendiente`, 404 |
| `POST /incidencias/{incidencia_id}/cierre` (JSON: `foto_antes`, `foto_despues`, `resumen_reparacion`) | A-09 | Valida (RN-18), estado `Solucionado`, `fecha_solucion`, historial | 400 falta foto o resumen, 403, 409, 404 |
| `POST /incidencias/{incidencia_id}/reapertura` | Compensación Saga 2 | RN-22, idempotente. Solo el BFF la llama | 404 |
| `GET /incidencias/historial` | Q-05 | RN-23. Filtros `fecha_desde`, `fecha_hasta`, `tipo`, `ubicacion`, `responsable_id`, paginado | 400 fechas inválidas |
| `GET /estadisticas/incidencias` | Q-11 | `agrupar_por` = `tipo`, `ubicacion` (agrupa por `zona`) o `estado`; `fecha_desde`, `fecha_hasta` sobre `fecha_reporte`. Agregación de MongoDB | 400 |
| `GET /estadisticas/zonas` | Q-12 | `ubicaciones` (dos o más zonas, separadas por comas), `tipo`, fechas. Cuenta por zona y porcentaje del total | 400 si hay menos de dos zonas |

**Índices** (RNF-02): `{ reportado_por, estado }`, `{ tecnico_id, estado }`, `{ estado, tipo, prioridad, zona }`, `{ fecha_reporte: -1 }`, `{ fecha_solucion: -1 }`.

**Pruebas mínimas:** cada regla RN-10 a RN-23 con un caso válido y uno inválido; campos de foto vacíos y más de 5 fotos; transición de estados completa; historial de solo agregar; reapertura idempotente (dos veces seguidas); estadísticas con datos conocidos; `zona` derivada.

### 6.3 `ms-proveedores` (Proveedores y Contratistas)

**Estructura a crear** (se conserva `main:app` y `crear_cliente()` porque las pruebas dependen de ellos):

```
main.py                        crea la app, incluye los routers, mantiene crear_cliente(), config y semilla
app/modelos.py                 modelos Pydantic de entrada y salida
app/repositorio.py             acceso a MongoDB con Motor
app/servicios/documentos.py    regla de vigencia (RN-32 a RN-34)
app/servicios/calificaciones.py  cálculo del promedio (D-12)
app/rutas/proveedores.py
app/rutas/ordenes.py
tests/test_proveedores.py, tests/test_ordenes.py
```

| Método y ruta | Operación | Qué hace | Errores clave |
|---------------|-----------|----------|---------------|
| `POST /proveedores` | A-10 | RN-30. 201 con `proveedor_id` | 400 |
| `GET /proveedores` | Q-06 | Filtros `especialidad`, `activo`, paginado, `X-Total-Count`. Incluye `calificacion_promedio` | |
| `GET /proveedores/{proveedor_id}` | Q-07 | Ficha (RN-39) | 400, 404 |
| `PUT /proveedores/{proveedor_id}` | A-11 | Edita datos y/o `activo` (RN-31) | 400, 404 |
| `POST /proveedores/{proveedor_id}/documentos` (JSON: `tipo_documento`, `fecha_vencimiento`, `archivo` como texto) | A-12 | RN-32, deja el anterior como histórico | 400, 404 |
| `GET /proveedores/{proveedor_id}/documentos/vigencia` | Q-08 | Documentos con `vigente` calculado y `apto_para_orden` (RN-33, RN-34) | 404 |
| `POST /ordenes-servicio` | A-13 | RN-35, RN-36, RN-37. 201 con `orden_id` | 400, 404 proveedor, 422 documentos no vigentes (con el detalle de qué falta) |
| `GET /ordenes-servicio` | Q-09 | Filtros `proveedor_id`, `incidencia_id`, `fecha_desde`, `fecha_hasta`, paginado. Incluye el nombre del proveedor | |
| `PUT /ordenes-servicio/{orden_id}/cancelacion` | Compensación Saga 1 | RN-37, idempotente | 404 |
| `POST /proveedores/{proveedor_id}/calificaciones` | A-14 | D-12. Devuelve `calificacion_id` y `calificacion_promedio` | 400, 404, 409 orden ya calificada |

**Índices:** `{ activo, especialidad }` en `proveedores`; `{ proveedor_id, fecha_emision: -1 }` e `{ incidencia_id }` en `ordenes_servicio`.

**Pruebas mínimas:** RN-32 (cargar dos ARL deja uno solo vigente); RN-35 con ARL vencida, con EPS faltante y con ambos vigentes; promedio con varias calificaciones; cancelación repetida; documento sin el texto `archivo` o sin fecha.

### 6.4 `ms-finanzas` (Finanzas y Presupuesto)

**Estructura:** igual que `ms-proveedores` (`app/modelos.py`, `app/repositorio.py`, `app/rutas/gastos.py`, `app/rutas/presupuestos.py`, `tests/`).

| Método y ruta | Operación | Qué hace | Errores clave |
|---------------|-----------|----------|---------------|
| `POST /gastos` | A-16 | RN-40, RN-41, RN-46. Acepta un gasto suelto o el lote de cierre `{incidencia_id, gastos:[...]}`; el lote se valida completo y se guarda como un solo documento, lo usa la Saga 2. 201 con `gasto_id` (o lista de ids) | 400 |
| `GET /gastos` | Q-14 | Filtros `incidencia_id`, `incidencia_ids`, `proveedor_id`, `concepto`, `fecha_desde`, `fecha_hasta`, paginado. Incluye `total_monto` y `total_por_incidencia` (RN-45). Los totales son sobre **todos** los gastos que cumplen el filtro, no solo la página | 400 |
| `GET /gastos/{gasto_id}` | Apoyo | Un gasto | 400, 404 |
| `PUT /presupuestos/{anio}` | A-17 | RN-43. `anio` entre 2000 y 2100, `monto_total` mayor que cero | 400 |
| `GET /presupuestos/{anio}/ejecucion` | Q-13 | RN-44 | 400 |

**Índices:** `{ incidencia_id }`, `{ "items.anio": 1, "items.concepto": 1 }` en `gastos`; `{ anio, vigente }` en `presupuestos`.

**Pruebas mínimas:** monto cero y negativo; concepto inválido; presupuesto redefinido deja uno vigente; ejecución con y sin presupuesto; porcentaje mayor a 100; totales por incidencia con lista; el mismo lote de cierre enviado dos veces no duplica; un lote con un gasto inválido no guarda ninguno.

### 6.5 `ms-comunicaciones` (Comunicación y Avisos)

**Estructura:** `app/modelos.py`, `app/repositorio.py`, `app/servicios/correo.py` (solo modo simulado), `app/rutas/avisos.py`, `app/rutas/notificaciones.py`, `tests/`.

| Método y ruta | Operación | Qué hace | Errores clave |
|---------------|-----------|----------|---------------|
| `POST /avisos` | A-15 | RN-50. Guarda con `fecha_publicacion` ahora y `publicado_por` y su nombre desde las cabeceras. 201 con `aviso_id`. **No envía correos**: el BFF pide el envío aparte | 400 |
| `GET /avisos` | Q-10 | `vigencia`, paginado, orden descendente (RN-51, RN-52) | 400 |
| `GET /avisos/{aviso_id}` | Apoyo | Un aviso | 400, 404 |
| `POST /notificaciones` | C-18, C-19, C-20 | Cuerpo: `tipo`, `referencia_id`, `asunto`, `mensaje`, `destinatarios` (lista de `correo` y `nombre`). Responde 202 enseguida, simula el envío en segundo plano y registra el resultado (RN-53 a RN-56) | 400 |

**Pruebas mínimas:** aviso vigente, anterior y futuro; `fecha_fin` menor que `fecha_inicio`; una notificación cuyo envío simulado falla queda `fallida` y el servicio sigue respondiendo; los correos no se guardan.

### 6.6 `api-bff` (capa de entrada)

**Estructura a crear** (RT-09, ya tiene `src/app.js` y `src/auth.js`):

```
src/app.js                     arma Express y registra las rutas
src/auth.js                    autenticar y requiereRol (ya existe)
src/clientes/<servicio>.js     un cliente HTTP por microservicio (cabeceras, tiempo de espera, errores)
src/orquestadores/             un archivo por caso de uso que cruza servicios (sección 8)
src/rutas/                     una por área: auth, usuarios, incidencias, proveedores, ordenes, finanzas, avisos, dashboard
src/errores.js                 traduce fallos de servicios a 502 y respuestas con la forma estándar
test/                          pruebas con servicios falsos
```

**Rutas.** Rol "Todos" significa cualquier usuario con sesión. El texto "pertenencia" quiere decir que el BFF aplica RN-21.

| Ruta | Operación | Roles | Qué hace el BFF |
|------|-----------|-------|-----------------|
| `POST /api/auth/login` | A-01 | Público | Reenvía (hecho) |
| `GET /api/usuarios`, `POST`, `PUT /{id}`, `PATCH /{id}/desactivar` | Q-15, A-03 a A-05 | Administrador | Reenvía, devuelve la lista en el formato D-07 (hecho salvo el formato) |
| `POST /api/incidencias` | A-06 | Residente | Reenvía a `ms-incidencias`. Después, sin esperar, notifica a los administradores (`nueva_incidencia`) |
| `GET /api/incidencias` | Q-03 | Administrador | Reenvía filtros |
| `GET /api/incidencias/mias` | Q-01 | Residente | Impone `reportado_por` del token |
| `GET /api/incidencias/asignadas` | Q-04 | Técnico | Impone `tecnico_id` del token |
| `GET /api/incidencias/historial` | Q-05 | Administrador | Pide el historial a `ms-incidencias` y los costos a `ms-finanzas` (Q-14 con `incidencia_ids`), suma `costo_total` |
| `GET /api/incidencias/{id}` | Q-02 | Todos, con pertenencia | Pide la incidencia, aplica RN-21 (403 si no corresponde) y agrega `costo_total` (solo visible para el Administrador) |
| `PUT /api/incidencias/{id}/asignacion` | A-07 | Administrador | Saga 1 (sección 8.1) |
| `PATCH /api/incidencias/{id}` | A-08, A-09 | Técnico | Si `estado` es `En proceso`, A-08. Si es `Solucionado`, A-09 con los campos de foto y Saga 2 (sección 8.2) |
| `GET /api/proveedores`, `GET /{id}`, `POST`, `PUT /{id}` | Q-06, Q-07, A-10, A-11 | Administrador | Reenvía |
| `POST /api/proveedores/{id}/documentos`, `GET .../documentos/vigencia` | A-12, Q-08 | Administrador | Reenvía |
| `POST /api/proveedores/{id}/calificaciones` | A-14 | Administrador | Reenvía |
| `GET /api/ordenes-servicio`, `POST` | Q-09, A-13 | Administrador | `POST` con Saga 1 si trae `incidencia_id` (sección 8.1) |
| `GET /api/gastos`, `POST /api/gastos` | Q-14, A-16 | Administrador | `POST` confirma antes que la incidencia exista (RN-42) |
| `PUT /api/presupuestos/{anio}`, `GET /api/presupuestos/{anio}/ejecucion` | A-17, Q-13 | Administrador | Reenvía |
| `GET /api/avisos` | Q-10 | Todos | Reenvía |
| `POST /api/avisos` | A-15 | Administrador | Guarda el aviso y, sin esperar, notifica a los residentes activos |
| `GET /api/dashboard` | Q-11, Q-12, Q-13 | Administrador | Composición en paralelo (sección 8.3) |
| `GET /api/resumen`, `/api/ping`, `/api/health` | Apoyo | Con sesión, público, público | Hecho |

Cada ruta valida el rol **antes** de llamar a un servicio (`requiereRol`). Cada ruta de un servicio responde con la forma de errores estándar, y un servicio caído o lento da 502.

### 6.7 Frontend

Opcional y al final (sección 00). Los archivos de `frontend/` están vacíos. El diseño de las demás está en el Anexo A.

---

## 7. Modelo de datos y datos de ejemplo

Fuente: sección "Modelado de datos" del Event Storming, con los ajustes de la sección 4. Todas las colecciones llevan `fecha_creacion` y `fecha_actualizacion`. Las referencias entre servicios son texto con el identificador. Los nombres de campo son los de la base; la API los expone según el OpenAPI.

### 7.1 Colecciones

**`usuarios_db.usuarios`**: `nombre`, `correo` (único, minúscula), `contrasena_hash`, `rol`, `activo`. Índices: único en `correo`; `{ rol, activo }`.

**`incidencias_db.incidencias`**

| Campo | Notas |
|-------|-------|
| `titulo`, `descripcion` | Texto (RN-11) |
| `tipo`, `prioridad`, `estado` | Listas de 3.5 |
| `ubicacion`, `zona` | `zona` derivada (D-08) |
| `reportado_por`, `reportado_por_nombre` | `usuario_id` y copia del nombre |
| `tecnico_id`, `tecnico_nombre` | Opcionales hasta asignar |
| `orden_id`, `proveedor_id` | Opcionales: orden de servicio asociada (D-06) |
| `fecha_reporte`, `fecha_asignacion`, `fecha_solucion` | Fechas |
| `fotos_reporte` | Arreglo de textos (enlace o nombre), máximo 5 |
| `foto_antes`, `foto_despues` | Texto, obligatorios para `Solucionado` |
| `resumen_reparacion` | Texto del técnico |
| `historial_estados` | Arreglo de solo agregar: `evento`, `estado_anterior`, `estado_nuevo`, `usuario_id`, `rol_actor`, `observacion`, `fecha` (RN-19) |

**`proveedores_db.proveedores`**: `nombre`, `especialidad`, `telefono`, `correo`, `activo`, `usuario_id` (opcional, H-01), `documentos` (arreglo de `{ documento_id, tipo_documento, archivo, fecha_vencimiento, vigente, fecha_carga }`), `calificaciones` (arreglo de `{ calificacion_id, orden_servicio_id, calidad_trabajo, cumplimiento_tiempos, respeto_presupuesto, comentario, fecha, calificado_por }`), `calificacion_promedio`.

**`proveedores_db.ordenes_servicio`**: `proveedor_id` (ObjectId, mismo servicio), `incidencia_id` (opcional), `tareas` (arreglo de texto, al menos una), `fecha_emision`, `fecha_programada`, `estado`, `emitida_por`, `bitacora_estados` (solo agregar, ADR-0008).

**`finanzas_db.gastos`**: cada documento tiene `incidencia_id`, `origen` (`cierre` o `manual`) e `items`, un arreglo de `{ gasto_id, concepto, descripcion, monto, fecha, anio, proveedor_id (opcional), registrado_por }`. Un gasto suelto es un documento con un solo elemento; el lote de cierre usa el `_id` de RN-46. Las consultas y totales separan los elementos con `$unwind`, y la API sigue mostrando gastos individuales.

**`finanzas_db.presupuestos`**: `anio`, `monto_total`, `vigente`, `definido_por`.

**`comunicaciones_db.avisos`**: `titulo`, `contenido`, `fecha_publicacion`, `fecha_inicio`, `fecha_fin`, `publicado_por`, `publicado_por_nombre`.

**`comunicaciones_db.notificaciones`**: `tipo`, `referencia_id`, `total_destinatarios`, `estado`, `modo` (`simulado`), `error`, `fecha_envio`. Sin correos.

### 7.2 Datos de ejemplo coherentes (D-16)

Cada servicio carga su `seed.json` solo si su colección está vacía. Los `_id` son fijos para que los servicios se refieran entre sí. Formato: `64f0` más 20 dígitos hexadecimales (24 caracteres en total, un `ObjectId` válido).

| Entidad | Prefijo | Identificadores |
|---------|---------|-----------------|
| Usuarios | `64f0` | `64f000000000000000000001` Ana Torres (Residente), `...0002` Luis Perez (Tecnico), `...0003` Marta Rios (Administrador), `...0004` Carlos Mejia (Residente), `...0005` Sofia Vargas (Tecnico) |
| Incidencias | `64f1` | `64f100000000000000000001` a `...0008` |
| Proveedores | `64f2` | `64f200000000000000000001` a `...0003` |
| Órdenes | `64f3` | `64f300000000000000000001` |
| Gastos | `64f4` | `64f400000000000000000001` a `...0006` |

Todos los usuarios de ejemplo usan la contraseña de desarrollo `Demo1234` (se cifra al cargar). Los usuarios se cargan en la fase 1 con su `_id` fijo.

| Incidencia | Título | Tipo | Zona y ubicación | Prioridad | Estado | Reporta | Técnico |
|------------|--------|------|------------------|-----------|--------|---------|---------|
| 1 | Bombillo dañado en el pasillo | `electrica` | Torre A, piso 3 | Media | Pendiente | Ana | sin asignar |
| 2 | Filtración en el parqueadero | `plomeria` | Sótano 1, rampa | Alta | En proceso | Carlos | Luis |
| 3 | Ascensor no responde | `ascensor` | Torre B, ascensor 1 | Alta | Pendiente | Carlos | Luis |
| 4 | Fuga en el baño de la piscina | `plomeria` | Zonas comunes, piscina | Media | Solucionado | Ana | Sofia |
| 5 | Ascensor con ruido | `ascensor` | Torre A, ascensor 1 | Media | Solucionado | Ana | Luis |
| 6 | Ascensor se detiene entre pisos | `ascensor` | Torre A, ascensor 1 | Alta | Solucionado | Carlos | Luis |
| 7 | Luminaria exterior fundida | `electrica` | Exterior, entrada | Baja | Pendiente | Ana | sin asignar |
| 8 | Puerta del parqueadero atascada | `otra` | Sótano 1, puerta norte | Media | En proceso | Carlos | Sofia |

Las incidencias solucionadas (4, 5 y 6) incluyen `foto_antes`, `foto_despues`, `resumen_reparacion`, `fecha_solucion` y su historial. Las fotos de ejemplo son nombres de archivo en texto. Con esto la comparación entre la Torre A y la Torre B ya muestra una diferencia (3 solucionadas y pendientes en la Torre A frente a 1 en la Torre B).

| Proveedor | Especialidad | Documentos |
|-----------|--------------|------------|
| 1 Eléctricos del Valle | Eléctrica | ARL y EPS vigentes (vencen en 2027-12-31) |
| 2 Plomería Express | Plomería | ARL vencida (2026-01-31) y EPS vigente: sirve para mostrar el rechazo de RF-14 |
| 3 Ascensores Andina | Ascensores | Sin documentos |

Orden 1: proveedor 1, incidencia 7, dos tareas, estado `Vigente`. Gastos: tres para la incidencia 6 (repuestos y mano de obra), dos para la 5 y uno para la 4, con fechas dentro de 2026. Presupuesto vigente de 2026: 12.000.000. Avisos: uno vigente (con `fecha_fin` en 2027) y dos anteriores.

Quien tenga un volumen de datos de una fase anterior debe correr `make limpiar` una vez para que se carguen estos datos de ejemplo.

---

## 8. Orquestación del BFF

### 8.1 Saga 1: asignar con orden de servicio (ADR-0010, DS-03, DS-07)

Hay dos puertas de entrada que comparten el mismo orquestador `asignar.js`:

**Entrada A, `PUT /api/incidencias/{id}/asignacion` (DS-03).** Cuerpo: `tecnico_id` y, opcional, `orden` con `proveedor_id`, `tareas`, `fecha_programada`.

1. Verifica el rol `Administrador`.
2. `GET /usuarios/{tecnico_id}` en `ms-usuarios`. Si no existe, no es `Tecnico` o está inactivo, responde **422**. No se escribió nada.
3. Si trae `orden`: `POST /ordenes-servicio` en `ms-proveedores` (**paso 1**). Si responde 422 por documentos, devuelve 422 con ese detalle. No se escribió nada.
4. `PUT /incidencias/{id}/asignacion` en `ms-incidencias` con `tecnico_id`, `tecnico_nombre` y, si hubo orden, `orden_id` y `proveedor_id` (**paso 2**).
5. Si el paso 2 falla (por ejemplo, la incidencia ya está `Solucionado`, 409) y se había creado una orden: **compensación** `PUT /ordenes-servicio/{orden_id}/cancelacion` y responde 409 con `compensacion: "aplicada"`.
6. Si todo salió bien responde 200 y, sin esperar, notifica al técnico (`incidencia_asignada`).

**Entrada B, `POST /api/ordenes-servicio` (DS-07).** Cuerpo: `proveedor_id`, `tareas`, `fecha_programada`, `incidencia_id` opcional.

1. Verifica el rol `Administrador`.
2. Si trae `incidencia_id`: `GET /incidencias/{id}` en `ms-incidencias`. Si no existe, 404.
3. `POST /ordenes-servicio` (**paso 1**). 422 si los documentos no están vigentes.
4. Si trae `incidencia_id`: `PUT /incidencias/{id}/asignacion` con `orden_id` y `proveedor_id` (**paso 2**). Si falla, **compensación** de cancelar la orden y responde 409 `compensacion: "aplicada"`.
5. Sin `incidencia_id` termina en el paso 3 con 201.

### 8.2 Saga 2: cerrar la incidencia y registrar el gasto (ADR-0010, DS-05, DS-11, D-05)

`PATCH /api/incidencias/{id}` con `estado: "Solucionado"` (JSON: `foto_antes`, `foto_despues`, `resumen_reparacion` y `gastos` opcional, una lista de `{ concepto, descripcion, monto, fecha? }`).

1. Verifica el rol `Tecnico`.
2. **Valida antes de escribir:** forma de `gastos` (concepto en lista, monto mayor que cero, descripción). Si hay error, 400 y no se escribió nada.
3. `POST /incidencias/{id}/cierre` en `ms-incidencias` (**paso 1**). Los errores del servicio (403, 409, 400, 404) se devuelven tal cual.
4. Si no hay gastos, termina con 200.
5. Si hay gastos: `POST /gastos` en `ms-finanzas` **con un solo envío en lote** (`{ incidencia_id, gastos: [...] }`, todo o nada) (**paso 2**). El lote se guarda como un solo documento identificado por la incidencia (RN-46), así que no queda un gasto suelto si otro falla.
6. Si el paso 2 falla: **compensación** `POST /incidencias/{id}/reapertura` (hasta 3 intentos con espera creciente). Responde **503** (finanzas no disponible o error) con `compensacion: "aplicada"` y el mensaje "La incidencia volvió a En proceso; vuelve a cerrarla".
7. Si la compensación también falla: responde 500 con `compensacion: "fallida"` y deja en el registro del BFF una línea `COMPENSACION_PENDIENTE` con la incidencia y el motivo. Como la reapertura es idempotente, se puede repetir llamándola de nuevo.
8. Si todo salió bien responde 200 con la incidencia y `gastos_registrados`.

**Si finanzas guarda pero no alcanza a responder** (tiempo agotado), la incidencia se reabre y el lote queda guardado. Al cerrarla otra vez con gastos, el lote nuevo **reemplaza** al anterior y no se duplica nada. El identificador es la incidencia, no el intento de cierre, porque una incidencia solo se cierra con éxito una vez (D-11). Límite aceptado: si se vuelve a cerrar **sin** gastos, el lote anterior se conserva y sigue sumando al costo.


El gasto suelto de `POST /api/gastos` (A-16, DS-11) no usa Saga: valida que la incidencia exista (RN-42) y registra.

### 8.3 Composición de lecturas (ADR-0009, DS-12)

| Lectura | De dónde sale | Detalle |
|---------|---------------|---------|
| `costo_total` en Q-02 | `ms-incidencias` más `ms-finanzas` (Q-14 con `incidencia_id`) | Si finanzas falla, `costo_total: null` y `advertencias: ["costos no disponibles"]` |
| Historial con costo (Q-05) | `ms-incidencias` (historial) más `ms-finanzas` (Q-14 con `incidencia_ids`, una sola llamada para toda la página) | Igual que arriba |
| `GET /api/dashboard` | En paralelo: `/estadisticas/incidencias` tres veces (`tipo`, `ubicacion`, `estado`), `/estadisticas/zonas` (si vienen `zonas`) y `/presupuestos/{anio}/ejecucion` | Responde `{ por_tipo, por_zona, por_estado, comparacion_zonas, presupuesto, advertencias }`. Cada bloque que falle va `null` |
| `GET /api/resumen` | Hecho | |

### 8.4 Notificaciones (RF-03, RF-05, RF-18; H-08)

El BFF resuelve los destinatarios y llama a `POST /notificaciones` de `ms-comunicaciones` **sin esperar** (`promise.catch(registrar)`). Un fallo no cambia la respuesta.

| Disparador | Destinatarios | `tipo` |
|------------|---------------|--------|
| Incidencia reportada (A-06) | Administradores activos: `GET /usuarios?rol=Administrador&activo=true` | `nueva_incidencia` |
| Incidencia asignada (A-07) | El técnico asignado (ya consultado en el paso 2 de la Saga 1) | `incidencia_asignada` |
| Aviso publicado (A-15) | Residentes activos: `GET /usuarios?rol=Residente&activo=true`, recorriendo todas las páginas | `aviso` |

El correo simulado incluye los datos que piden las historias de usuario: título, ubicación y prioridad para el administrador (HU-02).

### 8.5 Llamadas a servicios

- Tiempo de espera por llamada: `TIEMPO_ESPERA_MS` (5000 por defecto). En producción con arranque lento puede subirse.
- Un servicio que responde 4xx se devuelve al cliente con su mensaje. Uno que no responde, tarda de más o da 5xx se traduce a 502 (o 503 en la Saga 2).
- Las compensaciones reintentan hasta 3 veces con espera de 0,5, 1 y 2 segundos.
- Cada orquestador es un archivo propio y no contiene reglas de negocio (ADR-0005): solo secuencia, valida referencias y compensa.

---

## 9. Fases de construcción

Orden recomendado (sigue el orden de implementación del Event Storming) y tamaño relativo. **Imprescindibles para una buena demostración:** fases 2, 4 y 5 (el flujo principal y las dos Sagas). **Opcionales:** fases 3 y 6.

| Fase | Contenido | Repositorios | Tamaño | Días de trabajo aprox. |
|------|-----------|--------------|--------|------------------------|
| 0 | Preparación | sombrilla, `ms-usuarios`, todos (solo lectura) | S | 0,5 |
| 1 | Inicio de sesión y usuarios (sin pantallas) | `ms-usuarios`, `api-bff`, sombrilla | M | Construida, falta subirla |
| 2 | Incidencias | `ms-incidencias`, `api-bff`, sombrilla | L | 1,5 |
| 3 | Comunicaciones y avisos | `ms-comunicaciones`, `api-bff`, sombrilla | M | 0,5 a 1 |
| 4 | Proveedores, órdenes y Saga 1 | `ms-proveedores`, `api-bff`, sombrilla | M | 1 |
| 5 | Finanzas, costo y Saga 2 | `ms-finanzas`, `ms-incidencias`, `api-bff`, sombrilla | M | 1 |
| 6 | Dashboard y cierre | `api-bff`, sombrilla (más ajustes menores) | M | 1 |

Cada fase se entrega con este molde. Esta es la definición de terminado (DoD):

- [ ] Todas las operaciones de la fase cumplen sus reglas de negocio (sección 5) y sus casos de error.
- [ ] Pruebas automáticas nuevas en cada repositorio tocado, y todas las anteriores siguen pasando.
- [ ] `scripts/probar.sh` ampliado con las comprobaciones de la fase.
- [ ] `x-estado` de las operaciones hechas pasa a `implementado` y los OpenAPI quedan idénticos entre cada servicio y `docs/openapi/`.
- [ ] Docker: `make limpiar`, `make start` y `make probar` pasan desde cero.
- [ ] Recorrido de demostración de la fase ejecutado desde Insomnia con los roles que correspondan, y la carpeta de la fase guardada en `insomnia.json`.
- [ ] Documentación actualizada (sección 11).
- [ ] Un PR por repositorio, en el orden de 2.1, con el mensaje de commit propuesto mostrado a la persona.

### Fase 0: preparación (0,5 día)

1. **Subir la fase 1** (rama `feature/f1-login`): primero `ms-usuarios`, luego `api-bff`, al final la sombrilla.
2. **PR de decisiones en la sombrilla:** aplicar a la documentación las correcciones de la sección 4 (D-01, D-05 como "pendiente de confirmar", D-06, D-07, D-08, D-10, D-11), arreglar el enlace roto del Event Storming (`../diagramas/mapa-de-contextos.puml` debe apuntar a `../diagramas/img/mapa-de-contextos.puml`) y copiar este plan a `docs/plan-de-desarrollo.md`.
3. **`ms-usuarios`:** identificadores fijos y `X-Total-Count` (6.1). Agregar la columna de identificadores fijos al seed.
4. **Confirmación del equipo:** D-05 (gastos en el cierre). Sin esa confirmación no se empieza la fase 5.

*Demostración:* `make limpiar`, `make start`, `make probar` pasan y la sesión de las tres cuentas de ejemplo funciona.

### Fase 2: incidencias (1,5 días)

**Objetivo:** el ciclo completo de una incidencia desde Insomnia: reportar, asignar, poner en proceso, cerrar con evidencia, consultar el historial. (A-06 a A-09, Q-01 a Q-05 sin costo, RF-01 a RF-10, RF-20.)

| Repositorio | Tareas |
|-------------|--------|
| `ms-incidencias` | Reestructurar en capas (6.2). Modelo, validaciones, los endpoints de 6.2 salvo `estadisticas/*` (van en la fase 6). Reapertura incluida (se usa en la fase 5). Datos de ejemplo con ids fijos |
| `api-bff` | Clientes y rutas de incidencias (6.6), `autenticar` ya existente, cabeceras `x-usuario-*` (D-03), formato de listas D-07, pertenencia RN-21 en Q-02. El helper `notificar()` se deja listo y llamado en A-06 (si `ms-comunicaciones` aún no lo implementa, solo escribe una advertencia en el registro) |
| Sombrilla | Carpeta de la fase en `insomnia.json`, compose y `.env.example`, `probar.sh` ampliado, OpenAPI copiados |

**Pruebas de integración en `probar.sh` (con curl y los tokens de ejemplo):** reportar como Ana, asignar como Marta a Luis, poner en proceso como Luis, intento de poner en proceso como Sofia (403), cerrar sin foto (400), cerrar con fotos (200), consultar mis incidencias como Ana y ver solo las suyas, listar como Marta con filtros.

**Demostración:**
1. Ana reporta "Gotera en el salón comunal" con dos nombres de foto.
2. Marta ve la nueva incidencia, la asigna a Luis.
3. Luis entra, ve solo sus asignadas, la pone en proceso.
4. Luis la cierra con foto del antes, foto del después y resumen.
5. Ana ve el estado `Solucionado` y la evidencia. Sofia no puede cerrar la de Luis.
6. Marta consulta el historial de estados de la incidencia.

### Fase 3: comunicaciones y avisos (0,5 a 1 día)

**Objetivo:** que los correos de RF-03, RF-05 y RF-18 salgan (simulados) y que haya avisos para la comunidad. (A-15, Q-10, C-18 a C-20.)

| Repositorio | Tareas |
|-------------|--------|
| `ms-comunicaciones` | Reestructurar (6.5), avisos con vigencia, `POST /notificaciones` en segundo plano, modo simulado, registro de envíos, datos de ejemplo |
| `api-bff` | `GET /api/avisos`, `POST /api/avisos` con notificación a residentes (8.4), notificación a administradores al reportar y al técnico al asignar (las llamadas ya existen desde la fase 2) |
| Sombrilla | Carpeta de la fase en `insomnia.json`, `probar.sh` ampliado, compose y `.env.example` |

**Demostración:** reportar una incidencia como Ana y ver en `make logs` el correo simulado al administrador con título, ubicación y prioridad. Marta publica un aviso, y el registro muestra el correo a los residentes. Ana ve el aviso como vigente y los otros como anteriores. Apagar `ms-comunicaciones` (`docker compose stop ms-comunicaciones`) y reportar otra incidencia: el reporte funciona igual (H-08).

### Fase 4: proveedores, órdenes y Saga 1 (1 día)

**Objetivo:** gestionar contratistas con documentos y órdenes de servicio, aplicar RF-14 y mostrar la primera compensación. (A-10 a A-14, Q-06 a Q-09, RF-11 a RF-16.)

| Repositorio | Tareas |
|-------------|--------|
| `ms-proveedores` | Reestructurar (6.3), documentos con vigencia, órdenes con bitácora, cancelación idempotente, calificaciones, datos de ejemplo |
| `api-bff` | Rutas de proveedores y órdenes (6.6), orquestador `asignar.js` con las dos entradas (8.1) |
| `ms-incidencias` | Ajuste de `PUT /asignacion` para aceptar solo orden (D-06) si no estaba hecho |
| Sombrilla | Carpeta de la fase en `insomnia.json`, `probar.sh` ampliado, OpenAPI |

**Demostración de la regla RF-14:** Marta intenta crear una orden para "Plomería Express" (ARL vencida): rechazo con el mensaje de qué documento falta. Carga una ARL nueva y repite: se crea.

**Demostración de la Saga 1 (compensación):** Marta crea una orden para la incidencia 4 (ya `Solucionado`). El paso 1 crea la orden, el paso 2 falla con 409, el BFF cancela la orden. Se comprueba en "Órdenes del proveedor" que la orden aparece `Cancelada` y la respuesta dice `compensacion: "aplicada"`.

### Fase 5: finanzas, costo y Saga 2 (1 día)

**Objetivo:** registrar gastos, definir presupuesto, mostrar el costo de cada reparación y la segunda compensación. (A-16, A-17, Q-13, Q-14, Q-02 y Q-05 con costo, RF-09, RF-21, RF-22.) Requiere la confirmación de D-05.

| Repositorio | Tareas |
|-------------|--------|
| `ms-finanzas` | Reestructurar (6.4), gastos con lote de cierre en un solo documento (RN-46), presupuesto con histórico, ejecución anual, datos de ejemplo |
| `api-bff` | Rutas de gastos y presupuestos, orquestador `cerrar.js` (8.2) que reemplaza el cierre simple de la fase 2, composición de `costo_total` y del historial con costo (8.3) |
| `ms-incidencias` | Sin cambios de código previstos (la reapertura ya existe desde la fase 2); solo pruebas de la reapertura dentro del flujo |
| Sombrilla | Carpeta de la fase en `insomnia.json`, `probar.sh` ampliado, `docs/guia-demostracion.md` (sección 00) |

**Demostración de la Saga 2:**
1. Luis cierra una incidencia con un gasto de repuestos: queda `Solucionado` y Marta ve el costo total.
2. `docker compose stop ms-finanzas`.
3. Luis cierra otra incidencia con gastos: la respuesta es 503 con `compensacion: "aplicada"` y la incidencia vuelve a `En proceso` (se ve en su historial `reapertura_compensatoria`).
4. `docker compose start ms-finanzas`, Luis cierra de nuevo y ahora funciona.

### Fase 6: dashboard y cierre (1 día)

**Objetivo:** la vista del administrador para decidir, y dejar el proyecto listo para entregar. (Q-11, Q-12, Q-13, RF-23 a RF-25.)

| Repositorio | Tareas |
|-------------|--------|
| `ms-incidencias` | `GET /estadisticas/incidencias` y `GET /estadisticas/zonas` con agregaciones de MongoDB |
| `api-bff` | `GET /api/dashboard` (8.3), revisión final de que **toda** ruta valida rol |
| Sombrilla | Carpeta del dashboard en `insomnia.json`, `scripts/probar-flujo.sh` de punta a punta, **perfil seguro del compose** (ver abajo), documentación final y guía de demostración al día |

**Perfil seguro** (`docker-compose.seguro.yml`, comando `make start-seguro`): define `CLAVE_INTERNA` y quita las rutas `/ms-*` de Traefik (`traefik.enable=false` en los microservicios), para que solo `api-bff` sea público como exige ADR-0005. `probar.sh` envía la clave en sus llamadas directas cuando existe. Se documenta en `docs/entorno-de-desarrollo.md`.

**Cierre del proyecto:**
- `scripts/probar-flujo.sh`: login con los tres roles, reporte, asignación con orden, en proceso, cierre con gasto, costo visible, aviso, dashboard. Debe pasar en la CI.
- Marcar como `Aceptado` los ADR que ya están implementados (D-17).
- Revisar que ninguna ruta del OpenAPI quede en `esqueleto` o `planificado` si está construida.
- Verificar de nuevo desde un clon limpio: `make limpiar`, `make start`, `make probar`.

**Demostración final (guion de 5 minutos):** recorrer el flujo básico completo con los tres roles, mostrar la Saga 1 y la Saga 2 con compensación, el rechazo por documentos vencidos, el correo simulado, el dashboard con la comparación de la Torre A y la Torre B y el gasto frente al presupuesto.

---

## 10. Pruebas y verificación

### 10.1 Tipos de prueba

| Nivel | Dónde | Qué prueba | Cómo se corre |
|-------|-------|------------|---------------|
| Unitarias de reglas | Cada servicio | Cada regla RN con un caso válido y uno inválido | `npm test` o `pytest -q`, sin Docker ni MongoDB (repositorio en memoria o `mongomock-motor`) |
| Servicio con base real | Cada servicio | El repositorio de Mongoose o Motor contra MongoDB real (consultas, índices, agregaciones) | Dentro de `make start` con `probar.sh`. Si Claude Code no tiene Docker, se señala como "pendiente de verificar por la persona" |
| BFF con servicios falsos | `api-bff` | Roles, pertenencia, orquestación, compensaciones, composición parcial | `npm test`. Los servicios falsos fallan a pedido (código 409, 503, tiempo agotado) |
| Integración por el proxy | Sombrilla | Todo el sistema real | `make probar` y `scripts/probar-flujo.sh` |
| Contratos | Sombrilla | Los OpenAPI son válidos y las copias son idénticas | `openapi-spec-validator` y `diff` (agregar a la CI en la fase 6) |
| Manual con Insomnia | Personas | La demostración de cada fase, con Insomnia, mostrando las bases con `mongosh` | Guion de cada fase |

### 10.2 Pruebas obligatorias de las Sagas (en `api-bff`)

| Caso | Servicios falsos | Resultado esperado |
|------|------------------|--------------------|
| Saga 1 sin fallos | todos responden bien | 200, una orden y una asignación, una notificación pedida |
| Saga 1 documentos no vigentes | proveedores responde 422 | 422, ninguna llamada a incidencias |
| Saga 1 falla el paso 2 | incidencias responde 409 | 409, una llamada de cancelación, `compensacion: "aplicada"` |
| Saga 1 compensación repetida | cancelación responde éxito dos veces | Sin efecto doble |
| Saga 2 sin fallos | todos responden bien | 200, un cierre y un lote de gastos |
| Saga 2 gastos inválidos | no hace falta servicio | 400 antes de cualquier llamada |
| Saga 2 falla finanzas | finanzas responde 503 | 503, una llamada de reapertura, `compensacion: "aplicada"` |
| Saga 2 finanzas guarda y no responde | finanzas agota el tiempo y luego funciona | Reapertura; el segundo cierre reemplaza el lote y no duplica gastos |
| Saga 2 falla la compensación | reapertura falla 3 veces | 500, `compensacion: "fallida"`, línea `COMPENSACION_PENDIENTE` |
| Notificación caída | comunicaciones falla | La respuesta principal no cambia |

### 10.3 Datos de prueba

Las pruebas unitarias crean sus propios datos. Las de integración usan los datos de ejemplo de la sección 7.2 y no dependen de datos creados antes.

---

## 11. Documentación que se actualiza con cada fase

| Documento | Qué se cambia | Cuándo |
|-----------|---------------|--------|
| `docs/openapi/*.yaml` y `openapi.yaml` de cada servicio | `x-estado`, formas de petición y respuesta, parámetros nuevos (D-06 y D-07) | Cada fase |
| `README.md` de cada servicio | Endpoints construidos, variables de entorno, reglas importantes, cómo probar | Cada fase |
| `docs/queries-actions.md` | Valores sin tildes (D-01), input opcional `gastos[]` en A-09 (D-05) | Fase 0 y 5 |
| `docs/EventStorming/event-storming.md` | Campo `zona`, decisiones sobre H-04, H-07 y H-09, enlace del mapa de contextos | Fase 0 |
| `docs/adr/0005` a `0009` | Estado a "Aceptado" cuando se implementan (D-17); `0005` con la nota de las cabeceras `x-usuario-*` (D-03); `0010` sin el estado "Asignada" | Fases 2 a 6 |
| `docs/requerimientos/tecnicos.md` | RT-15 y RT-16 como "tentativo, no aplicado" | Fase 0 |
| `docs/estructura-del-repositorio.md` | Estructura real de cada servicio, `docs/guia-demostracion.md` | Fase 0 y 6 |
| `docs/entorno-de-desarrollo.md` | Variables nuevas, `make start-seguro`, usuarios de ejemplo | Fases 2 y 6 |
| `README.md` raíz | Tabla de usuarios de ejemplo, enlace a este plan | Fase 0 |
| `docs/descripcion-proyecto.md` | Quitar los textos "(Pendiente: ...)" (los completa una persona del equipo) | Fase 6 |
| `docs/evidencias/` | Capturas de cada demostración (las toma una persona) | Cada fase |

Ninguno de estos documentos incluye referencias externas a su origen académico ni a arquitecturas previas (2.2).

---

## 12. Cómo pedirle cada fase a Claude Code

Plantilla para pegar al empezar una fase (cambiar el número y el nombre):

> Lee `CLAUDE.md` y `docs/plan-de-desarrollo.md` (secciones 1 a 5, la ficha de cada servicio de la sección 6, la sección 8 y la sección 9). Vamos a construir la **Fase N: nombre**. Antes de escribir código, dime en pocas líneas qué archivos vas a crear o cambiar en cada repositorio y qué dudas tienes. Cuando yo confirme, construye con pruebas, deja el OpenAPI y la documentación al día y prepara los mensajes de commit sin ejecutarlos. Explícame en español sencillo qué hiciste y cómo lo pruebo. No hagas commit ni push.

Para trabajar en un solo repositorio de servicio, el `CLAUDE.md` de ese repositorio resume su ficha (responsabilidad, endpoints, reglas, datos y cómo probar) y remite a este plan para el detalle.

---

## 13. Trazabilidad: operaciones, servicio y fase

| Operación | Nombre | Servicio dueño | Fase |
|-----------|--------|----------------|------|
| A-01, A-03, A-04, A-05, Q-15 | Sesión y usuarios | `ms-usuarios` | 1 |
| A-02 | Cerrar sesión (sin endpoint, el cliente descarta el token) | `api-bff` y frontend | 1 |
| A-06 | Reportar incidencia | `ms-incidencias` | 2 |
| A-07 | Asignar a técnico | `ms-incidencias` (con validación y Saga en el BFF) | 2 y 4 |
| A-08 | Poner en proceso | `ms-incidencias` | 2 |
| A-09 | Cerrar con evidencia | `ms-incidencias` (Saga 2 en el BFF) | 2 y 5 |
| Q-01, Q-02, Q-03, Q-04 | Consultas de incidencias | `ms-incidencias` (Q-02 con costo en el BFF) | 2 y 5 |
| Q-05 | Historial de reparaciones | `ms-incidencias` con costo del BFF | 2 y 5 |
| Q-11, Q-12 | Estadísticas | `ms-incidencias` (dashboard en el BFF) | 6 |
| A-10, A-11, A-12, A-13, A-14, Q-06, Q-07, Q-08, Q-09 | Proveedores y órdenes | `ms-proveedores` | 4 |
| A-15, Q-10, C-18, C-19, C-20 | Avisos y notificaciones | `ms-comunicaciones` | 3 |
| A-16, A-17, Q-13, Q-14 | Gastos y presupuesto | `ms-finanzas` | 5 |
| Dashboard (RF-23 a RF-25) | Composición | `api-bff` | 6 |
| RF-28 | Restricción por rol | `api-bff` en cada ruta | 1 a 6 |

Cobertura de requerimientos: RF-01 a RF-10 (fase 2, RF-03 y RF-05 con la fase 3), RF-11 a RF-16 (fase 4), RF-17 a RF-19 (fase 3), RF-20 (fases 2 y 5), RF-21 y RF-22 (fase 5), RF-23 a RF-25 (fase 6), RF-26 a RF-28 (fase 1).

---

## 14. Pendientes que no puede hacer Claude Code

Estas tareas son de las personas del equipo y conviene hacerlas en paralelo:

- Subir cada fase con sus credenciales (commit, push y PR) y mezclar los PR en el orden indicado.
- **Confirmar D-05** (gastos en el cierre) antes de la fase 5.
- Exportar los PNG de los diagramas: `docs/diagramas/img/mapa-de-contextos.png` (hoy falta y el Event Storming lo enlaza) y las versiones actualizadas de DS-03, DS-05, DS-07 y DS-11 (sus PNG están desactualizados frente a los `.puml`). Se hace con la extensión de PlantUML en Visual Studio Code ("Export Current Diagram").
- Completar o quitar los textos "(Pendiente: ...)" de `docs/descripcion-proyecto.md` (integrantes del equipo y datos de la entrega).
- Tomar las capturas de evidencia de cada demostración (`docs/evidencias/`).
- Enviar los siete enlaces de los repositorios a quien revisa la entrega.
- Si algún día se activan Render, MongoDB Atlas, Cloudinary o un correo real, hacerlo en una fase aparte (D-09): crear las cuentas, cargar las variables de entorno y programar lo descrito en el Anexo A.

---

## Anexo A: diseño tentativo, no aplicado

Nada de este anexo se programa en este plan (sección 00). Se conserva como referencia para una fase futura.

### A.1 Archivos (fotos y documentos)

Versión local por ahora, con una capa intercambiable para pasar después a Cloudinary sin tocar el resto:

- `ms-incidencias` define `servicios/imagenes` con dos controladores (drivers): `local` (por defecto) y `cloudinary`. Se elige con `ALMACEN_IMAGENES=local|cloudinary`.
- `local` guarda en `/data/imagenes` (volumen de Docker `imagenes_data`) con nombre aleatorio (UUID) más extensión. El `url` guardado es `/api/archivos/<nombre>`. `api-bff` entrega ese archivo con `GET /api/archivos/:nombre`, que no exige token (para que las etiquetas `<img>` funcionen) y solo acepta nombres con formato UUID más extensión permitida. Es el mismo modelo de "URL pública con nombre imposible de adivinar" de Cloudinary.
- Límites: imágenes `image/jpeg`, `image/png`, `image/webp`; máximo 5 MB por archivo; máximo 5 fotos por reporte.
- Los documentos de seguridad social (ARL y EPS) son más sensibles: `ms-proveedores` los guarda en `/data/documentos` (volumen `documentos_data`) y **solo el Administrador los descarga** con `GET /api/proveedores/{id}/documentos/{documento_id}/archivo`. Tipos: PDF, JPEG o PNG, máximo 5 MB.

Además implicaría: `multer` en `ms-incidencias` y `api-bff`, `python-multipart` en `ms-proveedores`, `src/imagenes/` (local y Cloudinary), los volúmenes `imagenes_data` y `documentos_data`, las rutas `GET /api/archivos/{nombre}` y `GET /api/proveedores/{id}/documentos/{documento_id}/archivo`, y las variables `ALMACEN_IMAGENES`, `RUTA_IMAGENES`, `RUTA_DOCUMENTOS` y `CLOUDINARY_URL`.

### A.2 Correo real

`ms-comunicaciones` enviaría por SMTP solo si existen las variables `SMTP_HOST`, `SMTP_PORT`, `SMTP_USUARIO`, `SMTP_CLAVE`, `SMTP_REMITENTE`. Si no existen, trabaja en **modo simulado**: escribe el correo completo en el registro del servicio (visible con `make logs`), guarda la notificación con `modo: "simulado"` y `estado: "enviada"`. Esto permite demostrar RF-03, RF-05 y RF-18 sin cuentas reales. Usaría `aiosmtplib`.

### A.3 Pantallas (frontend)

HTML, CSS y JavaScript sin frameworks (RT-01). Responsivo (RNF-10), claro para personas sin conocimientos técnicos (RNF-09). Hay archivos vacíos para `index.html`, `css/estilos.css`, `js/api.js` (cliente con el token), `js/autenticacion.js` (sesión, barra de menú por rol), `paginas/login.html`, `paginas/dashboard.html`, `paginas/usuarios.html`.

Reglas del frontend:

- Todo texto que venga de la API se inserta con `textContent`, nunca con `innerHTML` (evita inyección de código).
- La barra superior muestra solo los enlaces que le corresponden al rol (se amplía en `Sesion.pintarBarra`).
- Cada página protegida empieza con `Sesion.exigir([...roles])`.
- Reportar una incidencia no pasa de 5 pasos (RNF-11).
- Los gráficos del dashboard se dibujan con barras CSS o SVG simples, sin librerías.
- Los mensajes de error de la API se muestran tal cual al usuario (ya están en español).

| Página | Roles | Contenido |
|--------|-------|-----------|
| `incidencias.html` | Todos, con vistas distintas | **Residente:** formulario de reporte (título, descripción, tipo, "zona, detalle", prioridad, fotos) y "Mis incidencias" con filtro por estado y detalle con fotos y evidencia. **Técnico:** "Mis asignadas", botón "Poner en proceso", formulario de cierre (dos fotos, resumen, gastos opcionales). **Administrador:** listado con filtros combinados y paginación, detalle con historial y costo, asignar técnico (lista de técnicos activos), crear orden de servicio desde la incidencia, historial de reparaciones con filtros |
| `proveedores.html` | Administrador | Lista y filtro por especialidad, crear y editar, desactivar, cargar documentos con vigencia visible, generar orden de servicio (con el error de documentos si falla), calificar, ficha con historial |
| `avisos.html` | Todos | Lista de vigentes y anteriores. El administrador ve además el formulario de publicación |
| `finanzas.html` (nueva) | Administrador | Registrar gasto, lista de gastos con filtros, definir presupuesto anual, ejecución del año con barra de porcentaje |
| `dashboard.html` | Todos | Todos ven su resumen. El administrador ve además estadísticas por tipo, zona y estado, comparación de zonas, gasto frente al presupuesto |
| `usuarios.html` | Administrador | Hecha en la fase 1 |

La página `finanzas.html` es una adición al árbol de `docs/estructura-del-repositorio.md` (actualizarlo).
