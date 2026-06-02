# Guía Paso a Paso: Práctica 2 - Nivel A (Visualización del Clima)

Este documento detalla la implementación del **Nivel A** de la Práctica 2. El objetivo consiste en exponer una API HTTP en Node-RED que lea datos meteorológicos de la base de datos PostgreSQL y desarrollar una interfaz web estática (HTML, CSS y JavaScript nativo) para visualizar la temperatura en tiempo real sin recargar la página.

---

## 1. Configuración del Endpoint API en Node-RED

Antes de crear la interfaz web, es necesario que Node-RED actúe como backend exponiendo un servicio RESTful. Esto se implementa en la pestaña **APIs** del flujo:

```mermaid
graph LR
    In[HTTP In: GET /api/clima] --> DB[PostgreSQL: Leer Clima]
    DB --> Out[HTTP Response: JSON + CORS]
```

### 1. Nodo HTTP Input (`GET /api/clima`)
*   **ID:** `api_http_in`
*   **Método:** `GET`
*   **URL:** `/api/clima`
*   **Propósito:** Escuchar peticiones entrantes en la dirección `http://localhost:1880/api/clima`.

### 2. Nodo PostgreSQL (`PostgreSQL Read`)
*   **ID:** `api_postgres`
*   **Sentencia SQL (Query):**
    ```sql
    SELECT id, temperatura, fecha_hora, localizacion 
    FROM clima 
    ORDER BY fecha_hora DESC 
    LIMIT 20;
    ```
    *   **Propósito:** Recupera las últimas 20 lecturas meteorológicas almacenadas en la base de datos, ordenadas cronológicamente de la más reciente a la más antigua.

### 3. Nodo HTTP Response (`Send JSON Data`)
*   **ID:** `api_http_response`
*   **Código de estado:** `200`
*   **Cabeceras configuradas (Headers):**
    *   `content-type`: `application/json` (Indica al navegador que los datos se devuelven en formato JSON).
    *   `Access-Control-Allow-Origin`: `*` (Cabecera de **CORS** crucial para permitir que la interfaz web consulte la API desde otro puerto o dominio local).

---

## 2. Desarrollo del Frontend Climatológico

La aplicación se ubica en el directorio `temperatura/` y consta de dos archivos:
*   [index.html](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/temperatura/index.html) (Estructura y lógica JS)
*   [style.css](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/temperatura/style.css) (Estilos visuales)

### A. Estructura HTML (`index.html`)

El HTML define un contenedor de datos estructurado en forma de tabla.

```html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Visor de Clima</title>
    <link rel="stylesheet" href="style.css">
    <!-- Enlace de navegación entre prácticas -->
    <a href="../divisas/index.html">Conversor de divisas</a>
</head>
<body>
    <h1>Últimos Datos Meteorológicos</h1>
    
    <table id="tabla-clima">
        <thead>
            <tr>
                <th>Localización</th>
                <th>Temperatura</th>
                <th>Fecha</th>
            </tr>
        </thead>
        <tbody>
            <!-- El contenido inicial se sobreescribe dinámicamente por JS -->
            <tr>
                <td colspan="3">Esperando datos de Node-RED...</td>
            </tr>
        </tbody>
    </table>
...
```

---

### B. Lógica en JavaScript (`index.html`)

El JavaScript se encarga de realizar la consulta asíncrona de datos en segundo plano, formatearlos y pintar la interfaz.

```javascript
// Endpoint del API expuesto por Node-RED
const URL_API = 'http://localhost:1880/api/clima';

function obtenerClima() {
    fetch(URL_API)
        .then(res => res.json()) // Parseo de la respuesta HTTP a JSON
        .then(registros => {
            const tbody = document.querySelector('#tabla-clima tbody');
            tbody.innerHTML = ''; // Vaciar la tabla

            // Obtiene la lectura
            const ultimoDato = registros[registros.length - 1];

            if (ultimoDato) {
                const tr = document.createElement('tr');
                
                // Conversión de la fecha ISO de base de datos a formato de fecha local
                const fechaLocal = new Date(ultimoDato.fecha_hora).toLocaleDateString();

                // Construcción de la fila de la tabla
                tr.innerHTML = `
                    <td>${ultimoDato.localizacion}</td>
                    <td>${ultimoDato.temperatura} °C</td>
                    <td>${fechaLocal}</td>
                `;
                tbody.appendChild(tr);
            } else {
                tbody.innerHTML = '<tr><td colspan="3">No hay datos en la BD.</td></tr>';
            }
        });
}

// Primera carga al abrir el sitio web
obtenerClima();

// Actualización en tiempo real cada 15 segundos sin recargar la página
setInterval(obtenerClima, 15000);
```

> [!WARNING]
> *Observación de Diseño:* Dado que el backend Node-RED devuelve las 20 últimas lecturas ordenadas descendentemente (`ORDER BY fecha_hora DESC`), la lectura más reciente se ubica en la posición `registros[0]`. La asignación `registros[registros.length - 1]` selecciona el último elemento, que en realidad equivale al registro **más antiguo de los 20 devueltos**. Para visualizar la última lectura de forma estricta, la línea debería modificarse a:
> `const ultimoDato = registros[0];`

---

### C. Diseño de Estilos (`style.css`)

El archivo CSS aplica estilos sencillos y limpios para centrar los elementos en pantalla y dotar de legibilidad a la tabla:

```css
body {
    display: flex;
    flex-direction: column;
    align-items: center; /* Centrado horizontal */
    font-family: sans-serif;
    margin-top: 50px;
}

table,
th,
td {
    border: 1px solid black; /* Bordes sólidos */
    border-collapse: collapse; /* Elimina la doble separación de bordes */
}

th,
td {
    padding: 10px; /* Separación interna del texto en celdas */
    text-align: left;
}
```
