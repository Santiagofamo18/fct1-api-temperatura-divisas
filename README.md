# Proyecto de temperatura y consolidación de divisas

Este sistema conecta fuentes de datos externas, procesa la información y la muestra en dos páginas web. La lógica de negocio está gestionada por Node-RED en el backend y los datos se almacenan en PostgreSQL. La interfaz visual está desarrollada con HTML, CSS y JavaScript estándar sin frameworks de terceros.

---

## 🛠️ Arquitectura de contenedores (Docker)

El despliegue completo se realiza mediante contenedores Docker detallados en [compose.yaml](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/compose.yaml).

*   **Servicio `node-red`**: Configurado a partir de [Dockerfile](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/Dockerfile). Instala los módulos `node-red-contrib-cron-plus` para planificación temporal, `node-red-contrib-postgresql` para la comunicación con la base de datos y `node-red-node-openweathermap` para la consulta del clima. Realiza peticiones externas, procesa los datos y los escribe en la base de datos. Expone APIs HTTP con CORS habilitado para permitir peticiones del cliente web.
*   **Servicio `postgres`**: Almacena las tablas de la base de datos de forma persistente a través de volúmenes de Docker.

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

---

## 📋 Funcionalidades del sistema

El proyecto cuenta con dos módulos principales de procesamiento.

### 1. Ingesta y visualización del clima (Nivel A)
Realiza consultas automáticas al servicio de OpenWeatherMap para obtener las condiciones climatológicas de Gandía. Guarda el valor de la temperatura, la fecha del registro y la localización en la tabla `clima`. Expone un endpoint en `GET /api/clima` en el puerto `1880` para servir los últimos 20 registros. El frontend se ubica en [temperatura/index.html](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/temperatura/index.html), consulta la API en segundo plano cada 15 segundos y actualiza la tabla del navegador.

### 2. Gestión y consolidación de divisas (Nivel B)
Realiza consultas diarias automáticas a las 12:00 del mediodía a tres APIs de cotizaciones mediante un nodo temporizador:
1.  **Frankfurter**: Devuelve datos del Banco Central Europeo usando el Euro (`EUR`) como base.
2.  **AwesomeAPI**: Servicio brasileño que publica cotizaciones con base en el Real Brasileño (`BRL`). Se calcula la conversión a euros mediante una regla de tres.
3.  **NBP API**: Banco Nacional de Polonia, que devuelve datos con base en el Zloty (`PLN`).

El flujo calcula el valor medio de los tipos de cambio diarios para evitar desviaciones. Guarda el histórico consolidado en la tabla `divisas` mediante un insert JSON optimizado con `ON CONFLICT (fecha, codigo) DO UPDATE` para evitar registros duplicados. El endpoint es `GET /api/divisas`. La interfaz de usuario está en [divisas/index.html](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/divisas/index.html). Permite introducir una cantidad, seleccionar la divisa y elegir la fecha para obtener la equivalencia en euros. Si no existen datos para el día seleccionado, muestra la lista de fechas disponibles en el histórico.

---

## ⚡ Guía de inicio rápido

### Requisitos previos
*   Docker Desktop instalado.

### Paso 1: Configurar variables de entorno
Crea una copia de [.env.example](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/.env.example) con el nombre `.env`:
```bash
cp .env.example .env
```
Edita el archivo `.env` para añadir las credenciales de PostgreSQL y la clave de acceso en la variable `OPENWEATHER_API_KEY`:
```env
POSTGRES_HOST=postgres
POSTGRES_PORT=5432
POSTGRES_DB=postgres
POSTGRES_USER=postgres
POSTGRES_PASSWORD=1234
OPENWEATHER_API_KEY=tu_clave_de_api_aquí
```

### Paso 2: Desplegar los servicios
Inicia la compilación y levantamiento de los contenedores en segundo plano:
```bash
docker compose up -d --build
```

### Paso 3: Puntos de acceso
*   **Editor de flujos de Node-RED:** `http://localhost:1880/`
*   **Endpoints HTTP:**
    *   Clima: `http://localhost:1880/api/clima`
    *   Divisas: `http://localhost:1880/api/divisas`
*   **Interfaces frontend:**
    *   [Tarjeta Meteorológica](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/temperatura/index.html)
    *   [Conversor de Divisas](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/divisas/index.html)

---

## 📂 Estructura de directorios

```text
├── divisas/               # Interfaz del conversor (HTML, CSS y JS)
├── temperatura/           # Interfaz de datos del clima (HTML, CSS y JS)
├── flow/                  # Archivo flows.json de Node-RED
├── docs/                  # Manuales explicativos y especificaciones de prácticas
├── Dockerfile             # Configuración de módulos para la imagen de Node-RED
└── compose.yaml           # Orquestación de servicios en Docker
```
