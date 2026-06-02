# Guía de Despliegue con Docker y Docker Compose

Este documento detalla la infraestructura de contenedores del proyecto y los pasos necesarios para desplegar y configurar el entorno local que contiene tanto el motor de bases de datos (**PostgreSQL**) como el orquestador de flujos (**Node-RED**).

---

## 1. Requisitos Previos

Antes de comenzar, asegúrate de tener instalado:
*   [Docker Desktop](https://www.docker.com/products/docker-desktop/) (o Docker Engine en Linux).
*   **Docker Compose** (normalmente incluido con Docker Desktop).

---

## 2. Configuración de Variables de Entorno

El despliegue requiere de ciertas credenciales y claves de APIs externas. Estas se configuran a través del archivo `.env`.

1.  Copia el archivo de plantilla `.env.example` y renómbralo a `.env`:
    ```bash
    cp .env.example .env
    ```
2.  Abre el archivo `.env` y rellena la variable `OPENWEATHER_API_KEY` con tu clave de API de OpenWeatherMap:
    ```env
    POSTGRES_HOST=postgres
    POSTGRES_PORT=5432
    POSTGRES_DB=postgres
    POSTGRES_USER=postgres
    POSTGRES_PASSWORD=1234
    OPENWEATHER_API_KEY=tu_clave_de_api_aqui
    ```

---

## 3. Arquitectura del Compose (`compose.yaml`)

El archivo `compose.yaml` define un entorno aislado con dos servicios conectados bajo una red privada:

```mermaid
graph TD
    subgraph Red: node-red-net
        node-red[Servicio: Node-RED <br> Puerto 1880]
        postgres[Servicio: PostgreSQL <br> Puerto 5432]
    end
    node-red-data[(Volumen: node-red-data)] ---> node-red
    pgdata[(Volumen: pgdata)] ---> postgres
    flow_local[(Volumen Local: ./flow)] ---> node-red
```

### Detalle de Servicios:
1.  **`node-red`**:
    *   **Puerto expuesto:** `1880:1880` (Consola de desarrollo y endpoints de APIs).
    *   **Volumen `/data`:** Almacena la configuración interna de Node-RED.
    *   **Volumen `/data/flow`:** Mapea el directorio local `./flow` para poder versionar y editar el archivo `flows.json` directamente desde tu IDE.
    *   **Variables de entorno:** Configura el huso horario (`TZ=Europe/Madrid`) y pasa las credenciales de base de datos e inyecta la clave `OPENWEATHER_API_KEY`.
2.  **`postgres`**:
    *   **Puerto expuesto:** `5432:5432` (Para conectarse externamente a la base de datos con herramientas tipo DBeaver o pgAdmin).
    *   **Volumen `/var/lib/postgresql`:** Mapea los ficheros binarios del motor SQL al volumen persistente `pgdata`.

---

## 4. Comandos de Despliegue

### Levantar el entorno
Para construir las imágenes personalizadas y levantar los servicios en segundo plano:
```bash
docker compose up -d --build
```

### Comprobar el estado de los contenedores
```bash
docker compose ps
```

### Ver logs en tiempo real
Para monitorizar el arranque de Node-RED o errores de base de datos:
```bash
docker compose logs -f
```

### Detener los servicios
Para apagar los contenedores sin borrar los datos guardados en los volúmenes:
```bash
docker compose down
```

### Destruir todo (Limpieza completa)
Si deseas borrar las bases de datos locales y empezar desde cero (precaución: borra los datos guardados en los volúmenes):
```bash
docker compose down -v
```
