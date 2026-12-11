#!/usr/bin/env bash
# Clona (o actualiza) los repositorios de los servicios dentro de services/.
# Uso: bash scripts/clonar-servicios.sh
# Variables opcionales: ORG (cuenta de GitHub) y RAMA (rama a usar, por defecto main).
set -euo pipefail

cd "$(dirname "$0")/.."

ORG="${ORG:-SAMBER2213}"
RAMA="${RAMA:-main}"
SERVICIOS="api-bff ms-usuarios ms-incidencias ms-proveedores ms-finanzas ms-comunicaciones"

mkdir -p services

for servicio in $SERVICIOS; do
  destino="services/$servicio"
  if [ -d "$destino/.git" ]; then
    echo "Actualizando $servicio (rama $RAMA)"
    git -C "$destino" fetch --quiet origin "$RAMA"
    git -C "$destino" checkout --quiet "$RAMA"
    git -C "$destino" pull --quiet --ff-only origin "$RAMA"
  elif [ -d "$destino" ] && [ -n "$(ls -A "$destino")" ]; then
    echo "La carpeta $destino existe pero no es un repositorio. Borrala y vuelve a ejecutar el comando."
    exit 1
  else
    echo "Clonando $servicio (rama $RAMA)"
    git clone --quiet --branch "$RAMA" "https://github.com/$ORG/$servicio.git" "$destino"
  fi
done

echo "Listo: los 6 servicios estan en services/"
