# Guía del Nivel A: Obtención y registro del clima

Este documento detalla el desarrollo de un flujo de automatización en Node-RED. El objetivo es consultar de forma periódica los datos de una API meteorológica mediante el nodo oficial de OpenWeatherMap, y almacenar esta información en una base de datos PostgreSQL bajo un entorno contenerizado con Docker.

---

## 1. Configuración de la API del clima

Para esta tarea se utiliza el nodo especializado de OpenWeatherMap en Node-RED. Este nodo encapsula las llamadas HTTP a la API externa para simplificar la obtención del clima.

*   **Proveedor:** OpenWeatherMap.
*   **Nodo utilizado:** `openweathermap` (incluido en el paquete npm `node-red-node-openweathermap`).
*   **Parámetros configurados:**
    *   **City:** `Gandia`
    *   **Country:** `Spain`
    *   **Language:** `es` (para recibir la descripción climatológica en español).
    *   **Weather Type:** `current` (obtiene el estado climatológico actual).
*   **Autenticación:** Requiere registrarse en OpenWeatherMap para obtener una clave. Esta clave se asocia en las credenciales del nodo dentro del editor de Node-RED.

---

## 2. Preparación del Dockerfile

El contenedor de Node-RED requiere módulos adicionales para el funcionamiento de la base de datos y la API meteorológica. Se añaden las dependencias npm requeridas en el archivo `Dockerfile`:

```dockerfile
FROM nodered/node-red:latest

RUN npm install --no-audit --no-update-notifier --no-fund --save --save-prefix="~" --production \
    node-red-contrib-cron-plus \
    node-red-contrib-postgresql \
    node-red-node-openweathermap
```

El despliegue del entorno se realiza con el comando `docker compose up -d --build`.

---

## 3. Lógica del flujo en Node-RED

El proceso se divide en dos flujos independientes dentro del panel Flow 1 para evitar problemas con las sentencias preparadas de PostgreSQL (*prepared statements*).

### Flujo I: Inicialización de la base de datos

Este flujo se ejecuta una única vez al arrancar el contenedor para asegurar la existencia de las tablas sin saturar el sistema en cada lectura.

```mermaid
graph LR
    Start[Inject: Al arrancar] --> Setup[PostgreSQL: Crear tablas]
```

*   **Nodo Inject (`On Startup`):** Configurado para dispararse de forma automática tras 0.5 segundos de retraso al iniciar el servicio.
*   **Nodo PostgreSQL (`Database Setup`):** Ejecuta el script SQL para la creación de tablas:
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

### Flujo II: Registro periódico del clima

Este flujo realiza la consulta y almacenamiento de los datos climatológicos.

```mermaid
graph LR
    A[Inject: Iniciar consulta] --> B[Nodo OpenWeatherMap]
    B --> C[Función: Estructurar datos]
    B --> E[Debug]
    C --> D[PostgreSQL: Insertar registro]
```

#### Paso 1: Nodo Inject
Actúa como disparador temporizado para activar el flujo según el intervalo definido.

#### Paso 2: Nodo OpenWeatherMap
Realiza la consulta y genera un objeto en `msg.payload` con los valores de temperatura en Celsius (`tempc`) y el nombre de la ciudad (`location`).

#### Paso 3: Nodo Function (`prepare query`)
Comprueba que los datos de entrada sean válidos y genera los parámetros que se enviarán a la consulta SQL:
```javascript
let data = msg.payload;
if (!data || data.tempc === undefined) {
    return null; // Detiene el flujo en caso de error o datos vacíos
}

const temperatura = data.tempc;
const localizacion = data.location;
const fechaHora = new Date().toISOString();

msg.params = [temperatura, fechaHora, localizacion];
return msg;
```

#### Paso 4: Nodo PostgreSQL
Realiza la inserción del registro utilizando la consulta parametrizada:
```sql
INSERT INTO clima (temperatura, fecha_hora, localizacion) 
VALUES ($1, $2, $3);
```
> [!IMPORTANT]
> No se deben agrupar comandos DDL (como `CREATE TABLE`) y comandos DML (como `INSERT`) en consultas parametrizadas en un mismo nodo. El driver de PostgreSQL trata estas consultas como sentencias preparadas y devolverá un error de tipo `cannot insert multiple commands into a prepared statement`. La separación en dos flujos independientes evita este problema.

---

## 4. Estructura de la tabla clima

| Campo | Tipo de datos | Descripción | Restricciones |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | Identificador autoincremental de la lectura | `PRIMARY KEY` |
| `temperatura` | `DECIMAL(5, 2)` | Temperatura actual en grados Celsius | - |
| `fecha_hora` | `TIMESTAMP WITH TIME ZONE` | Fecha y hora exacta de la lectura | `DEFAULT CURRENT_TIMESTAMP` |
| `localizacion` | `VARCHAR(255)` | Nombre de la localidad del registro | - |
