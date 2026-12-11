# Comandos comunes. Uso: make <comando>
.PHONY: clonar actualizar start stop build logs ps probar limpiar

clonar: ## Clona los repositorios de los servicios dentro de services/
	bash scripts/clonar-servicios.sh

actualizar: ## Trae los ultimos cambios de los repositorios de los servicios
	bash scripts/clonar-servicios.sh

start: clonar ## Clona los servicios, construye y levanta todo el entorno
	docker compose up -d --build

stop: ## Baja los contenedores (conserva los datos)
	docker compose down

build: clonar ## Reconstruye las imagenes sin usar cache
	docker compose build --no-cache

logs: ## Muestra los registros de todos los servicios
	docker compose logs -f --tail=50

ps: ## Lista los contenedores y su estado
	docker compose ps

probar: ## Prueba los endpoints a traves del proxy
	./scripts/probar.sh

limpiar: ## Baja los contenedores y borra los datos guardados
	docker compose down -v
