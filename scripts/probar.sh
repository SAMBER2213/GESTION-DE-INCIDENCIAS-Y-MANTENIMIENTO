#!/usr/bin/env bash
# Prueba rapida del entorno completo a traves del proxy (puerto 9080).
BASE="${BASE:-http://localhost:9080}"
fallos=0

probar() {
  descripcion="$1"; ruta="$2"
  codigo=$(curl -s -o /dev/null -w "%{http_code}" "$BASE$ruta")
  if [ "$codigo" = "200" ]; then
    echo "OK     $descripcion  ($ruta)"
  else
    echo "FALLO  $descripcion  ($ruta) -> HTTP $codigo"
    fallos=$((fallos + 1))
  fi
}

probar "api-bff ping"                 /api/ping
probar "api-bff health (todos)"       /api/health
probar "ms-usuarios ping"             /ms-usuarios/ping
probar "ms-usuarios health"           /ms-usuarios/health
probar "ms-usuarios lista"            /ms-usuarios/usuarios
probar "ms-incidencias ping"          /ms-incidencias/ping
probar "ms-incidencias health"        /ms-incidencias/health
probar "ms-incidencias lista"         /ms-incidencias/incidencias
probar "ms-proveedores ping"          /ms-proveedores/ping
probar "ms-proveedores health"        /ms-proveedores/health
probar "ms-proveedores lista"         /ms-proveedores/proveedores
probar "ms-finanzas ping"             /ms-finanzas/ping
probar "ms-finanzas health"           /ms-finanzas/health
probar "ms-finanzas lista"            /ms-finanzas/gastos
probar "ms-comunicaciones ping"       /ms-comunicaciones/ping
probar "ms-comunicaciones health"     /ms-comunicaciones/health
probar "ms-comunicaciones lista"      /ms-comunicaciones/avisos

# Fase 1: sesion y permisos
esperar() {
  descripcion="$1"; esperado="$2"; shift 2
  codigo=$(curl -s -o /dev/null -w "%{http_code}" "$@")
  if [ "$codigo" = "$esperado" ]; then
    echo "OK     $descripcion  ($codigo)"
  else
    echo "FALLO  $descripcion  -> HTTP $codigo, se esperaba $esperado"
    fallos=$((fallos + 1))
  fi
}

entrar() {
  curl -s -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' \
    -d "{\"correo\":\"$1\",\"contrasena\":\"Demo1234\"}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p'
}

admin=$(entrar marta@ejemplo.com)
residente=$(entrar ana@ejemplo.com)
if [ -z "$admin" ] || [ -z "$residente" ]; then
  echo "FALLO  no se pudo iniciar sesion (si hay datos de una version anterior: docker compose down -v)"
  fallos=$((fallos + 1))
fi

esperar "login con clave errada"            401 -X POST "$BASE/api/auth/login" -H 'Content-Type: application/json' -d '{"correo":"ana@ejemplo.com","contrasena":"incorrecta1"}'
esperar "usuarios sin sesion"               401 "$BASE/api/usuarios"
esperar "usuarios como residente"           403 "$BASE/api/usuarios" -H "Authorization: Bearer $residente"
esperar "usuarios como administrador"       200 "$BASE/api/usuarios" -H "Authorization: Bearer $admin"
esperar "resumen sin sesion"                401 "$BASE/api/resumen"
esperar "api-bff resumen compuesto"         200 "$BASE/api/resumen" -H "Authorization: Bearer $admin"

echo
if [ "$fallos" -eq 0 ]; then echo "Todas las pruebas pasaron"; else echo "$fallos prueba(s) fallaron"; exit 1; fi
