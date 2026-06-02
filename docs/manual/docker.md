# Guía de despliegue con Docker y Docker Compose

Este documento detalla la infraestructura de contenedores y los comandos requeridos para iniciar el entorno local del proyecto. Se despliegan de forma coordinada el motor de bases de datos PostgreSQL y el gestor de flujos Node-RED.

---

## 1. Requisitos previos

El sistema requiere el software Docker Desktop en Windows o macOS. Para entornos Linux, es necesario contar con Docker Engine. La herramienta Docker Compose se encuentra integrada en estas distribuciones.

---

## 2. Configuración de variables de entorno

Las claves de acceso y contraseñas de las APIs se leen desde un archivo de configuración local para evitar su exposición pública en repositorios.

1.  Crear una copia de `.env.example` con el nombre `.env`:
    ```bash
    cp .env.example .env
    ```
2.  Editar el archivo `.env` y configurar la clave de OpenWeatherMap en la variable `OPENWEATHER_API_KEY`:
    ```env
    POSTGRES_HOST=postgres
    POSTGRES_PORT=5432
    POSTGRES_DB=postgres
    POSTGRES_USER=postgres
    POSTGRES_PASSWORD=1234
    OPENWEATHER_API_KEY=tu_clave_de_api_aquí
    ```

---

## 3. Estructura de servicios en compose.yaml

El entorno crea una red privada aislada llamada `node-red-net` para comunicar ambos servicios de manera interna.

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

### Configuración detallada:
1.  **`node-red`**:
    *   **Puerto de red:** `1880:1880`. Se utiliza para la interfaz de desarrollo y el consumo de endpoints de las APIs.
    *   **Volumen `/data`:** Almacena los ficheros de configuración del servicio.
    *   **Volumen local `./flow`:** Mapea el directorio local a `/data/flow`. Permite gestionar y editar el archivo `flows.json` directamente en el editor de código.
    *   **Variables de entorno:** Configura el huso horario de Madrid y expone las credenciales de PostgreSQL junto con la clave de OpenWeather.
2.  **`postgres`**:
    *   **Puerto de red:** `5432:5432`. Habilita el acceso externo a la base de datos a través de gestores visuales como DBeaver o pgAdmin.
    *   **Volumen persistente `pgdata`:** Guarda los datos generados por el gestor de bases de datos en `/var/lib/postgresql`.

---

## 4. Comandos de control de contenedores

### Iniciar los contenedores
Construye las imágenes personalizadas e inicia los servicios en segundo plano:
```bash
docker compose up -d --build
```

### Comprobar el estado del despliegue
```bash
docker compose ps
```

### Ver logs en tiempo real
Muestra las salidas del sistema y errores de los servicios:
```bash
docker compose logs -f
```

### Detener los servicios
Detiene y apaga los contenedores activos. Los datos almacenados en las bases de datos no se eliminan:
```bash
docker compose down
```

### Eliminación completa de recursos
Detiene los servicios y destruye las bases de datos creadas en los volúmenes locales (precaución: esta operación no es reversible):
```bash
docker compose down -v
```
