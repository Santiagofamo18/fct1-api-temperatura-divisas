# Guía Paso a Paso: Práctica 1 - Nivel A (Tarjeta Meteorológica)

Este documento detalla la implementación del **Nivel A** de la Práctica 1. El objetivo es configurar un flujo automatizado en **Node-RED** que consulte periódicamente datos meteorológicos de una localización específica mediante el nodo oficial de **OpenWeatherMap** (`node-red-node-openweathermap`) y almacene dicha información de manera estructurada en una base de datos **PostgreSQL**, ejecutándose todo bajo un entorno contenerizado con **Docker**.

---

## 1. Origen y Obtención de la API Meteorológica

Para esta práctica se utiliza el nodo especializado de **OpenWeatherMap** en Node-RED. Este nodo encapsula y simplifica la llamada HTTP externa, procesando directamente la respuesta y devolviendo un objeto simplificado.

*   **Proveedor:** [OpenWeatherMap](https://openweathermap.org/)
*   **Nodo Utilizado:** `openweathermap` (incluido en el paquete npm `node-red-node-openweathermap`).
*   **Parámetros del nodo:**
    *   **City:** `Gandia`
    *   **Country:** `Spain`
    *   **Language:** `es` (Configura la descripción climatológica en español).
    *   **Weather Type (wtype):** `current` (Obtiene el clima en tiempo real actual).
*   **Autenticación:** Requiere registrarse en OpenWeatherMap para obtener una *API Key* gratuita. Esta clave se asocia a la configuración de credenciales del nodo `openweathermap` dentro del panel de Node-RED.

---

## 2. Infraestructura y Entorno (Docker)

El sistema completo se ejecuta en un entorno contenerizado. Para que el nodo de OpenWeatherMap esté disponible en el contenedor de Node-RED, se añade al archivo `Dockerfile`:

### Modificaciones en el `Dockerfile`
Se instala el paquete `node-red-node-openweathermap` a través de npm durante la construcción del contenedor de Node-RED:

```dockerfile
FROM nodered/node-red:latest

# Instalar dependencias de Node-RED
RUN npm install --no-audit --no-update-notifier --no-fund --save --save-prefix="~" --production \
    node-red-contrib-cron-plus \
    node-red-contrib-postgresql \
    node-red-node-openweathermap
```

El despliegue completo se realiza con `docker compose up -d --build` para asegurar que Docker descargue e instale el nuevo módulo.

---

## 3. Configuración Detallada del Flujo en Node-RED

El flujo está ubicado en la pestaña **Flow 1**. Se divide en dos flujos independientes para evitar errores de comandos múltiples en sentencias preparadas de PostgreSQL (*prepared statements*).

### Flujo I: Inicialización de la Base de Datos (Se ejecuta una única vez)
Este flujo asegura que las tablas existan antes de realizar cualquier lectura, sin sobrecargar la base de datos en cada consulta.

```mermaid
graph LR
    Start[Inject: On Startup] --> Setup[PostgreSQL: Database Setup]
```

*   **Nodo Inject (`On Startup`):**
    *   **Configuración:** Activado para inyectarse una sola vez al arrancar (`once: true`) tras un retraso de 0.5 segundos (`onceDelay: 0.5`).
*   **Nodo PostgreSQL (`Database Setup`):**
    *   **Consulta (Query) ejecutada:**
        ```sql
        CREATE TABLE IF NOT EXISTS clima (
            id SERIAL PRIMARY KEY,
            temperatura DECIMAL(5, 2),
            fecha_hora TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
            localizacion VARCHAR(255)
        );

        CREATE TABLE IF NOT EXISTS divisas (
            id SERIAL PRIMARY KEY,
            fecha DATE NOT NULL,
            codigo VARCHAR(10) NOT NULL,
            media NUMERIC(20,6) NOT NULL,
            num_apis SMALLINT NOT NULL,
            CONSTRAINT unique_fecha_codigo UNIQUE (fecha, codigo)
        );
        ```

---

### Flujo II: Ingesta Periódica del Clima

```mermaid
graph LR
    A[Inject: Consultar Clima] --> B[OpenWeatherMap Node]
    B --> C[Function: prepare query]
    B --> E[Debug 1]
    C --> D[PostgreSQL Node: Insert Clima]
```

#### Paso 1: Nodo Inject (`Consultar Clima`)
*   **Tipo:** `inject`
*   **ID:** `8ee35b474d548c53`
*   **Propósito:** Actuar como disparador manual o temporizado del flujo.

#### Paso 2: Nodo OpenWeatherMap (`openweathermap`)
*   **Tipo:** `openweathermap`
*   **ID:** `ba19dbd8626665f8`
*   **Propósito:** Consultar el clima para Gandia (España) de forma directa y simplificada.
*   **Estructura de Salida (msg.payload):**
    El nodo genera un objeto plano que contiene:
    *   `tempc`: Temperatura actual en Celsius.
    *   `location`: Nombre del municipio (ej. "Gandia").
    *   `weather`: Descripción corta del clima.
    *   `humidity`: Porcentaje de humedad.

#### Paso 3: Nodo Function (`prepare query`)
*   **Tipo:** `function`
*   **ID:** `090bdfcf5b0baa93`
*   **Propósito:** Validar que la respuesta contenga datos y estructurar los parámetros para la inserción SQL.
*   **Código JavaScript:**
    ```javascript
    let data = msg.payload;
    // Comprobar que el nodo devolvió una temperatura válida
    if (!data || data.tempc === undefined) {
        return null; // Detiene el flujo en caso de error
    }
    
    const temperatura = data.tempc;
    const localizacion = data.location;
    // Generar la marca temporal en formato ISO
    const fechaHora = new Date().toISOString();
    
    // Preparación de los parámetros para el nodo de Postgres ($1, $2, $3)
    msg.params = [temperatura, fechaHora, localizacion];
    return msg;
    ```

#### Paso 4: Nodo PostgreSQL (`PostgreSQL`)
*   **Tipo:** `postgresql`
*   **ID:** `66def3d3f8e8dc8a`
*   **Sentencia SQL (Query):**
    ```sql
    INSERT INTO clima (temperatura, fecha_hora, localizacion) 
    VALUES ($1, $2, $3);
    ```
    > [!IMPORTANT]
    > **Nota Técnica:** Se ha removido la sentencia `CREATE TABLE IF NOT EXISTS` de este nodo. Al usar consultas parametrizadas (`$1`, `$2`, `$3`), PostgreSQL las ejecuta como una sentencia preparada (*prepared statement*). Si se intentan agrupar múltiples comandos distintos (como un DDL `CREATE TABLE` y un DML `INSERT`) dentro de una sola sentencia preparada, el driver lanzará el error `cannot insert multiple commands into a prepared statement` (Código 42601). La separación en el **Flujo I** soluciona este problema definitivamente.

---

## 4. Estructura de la Tabla en la Base de Datos

| Campo | Tipo de Datos | Descripción | Restricciones |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | Identificador autoincremental de la lectura | `PRIMARY KEY` |
| `temperatura` | `DECIMAL(5, 2)` | Temperatura registrada en Celsius | Permite decimales |
| `fecha_hora` | `TIMESTAMP WITH TIME ZONE` | Momento exacto del registro del dato | `DEFAULT CURRENT_TIMESTAMP` |
| `localizacion` | `VARCHAR(255)` | Nombre de la ciudad (ej. "Gandia") | - |
