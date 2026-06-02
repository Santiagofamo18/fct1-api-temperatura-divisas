# Guía Paso a Paso: Práctica 2 - Nivel B (Conversor de Divisas)

Este documento detalla la implementación del **Nivel B** de la Práctica 2. El objetivo consiste en exponer una API HTTP en Node-RED que entregue los datos históricos consolidados de divisas y desarrollar un frontend interactivo (HTML, CSS y JS nativo) que actúe como un conversor dinámico de monedas extranjeras a Euros (EUR), permitiendo seleccionar la moneda de origen, la cantidad y la fecha exacta de la cotización histórica.

---

## 1. Configuración del Endpoint API en Node-RED

El backend expone las cotizaciones consolidadas del histórico de divisas mediante un endpoint REST. En la pestaña **APIs** de Node-RED se define el siguiente flujo:

```mermaid
graph LR
    In[HTTP In: GET /api/divisas] --> DB[PostgreSQL: Leer Divisas]
    DB --> Out[HTTP Response: JSON + CORS]
```

1.  **Nodo HTTP Input (`GET /api/divisas`)**
    *   **ID:** `api_http_divisas_in`
    *   **Método:** `GET`
    *   **URL:** `/api/divisas`
    *   **Propósito:** Escuchar peticiones HTTP GET en la URL `http://localhost:1880/api/divisas`.
2.  **Nodo PostgreSQL (`PostgreSQL Read Divisas`)**
    *   **ID:** `api_divisas_postgres`
    *   **Sentencia SQL (Query):**
        ```sql
        SELECT id, fecha, codigo, media, num_apis 
        FROM divisas 
        ORDER BY fecha DESC;
        ```
        *   **Propósito:** Recuperar el listado completo de divisas del histórico ordenado cronológicamente por fecha descendente.
3.  **Nodo HTTP Response (`Send JSON Divisas`)**
    *   **ID:** `api_http_divisas_response`
    *   **Cabeceras configuradas:**
        *   `content-type`: `application/json`
        *   `Access-Control-Allow-Origin`: `*` (Cabecera de CORS habilitada para desarrollo frontend desacoplado).

---

## 2. Desarrollo del Frontend Financiero

La interfaz de usuario del conversor de divisas se sitúa en la carpeta `divisas/` y se compone de:
*   [index.html](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/divisas/index.html) (Estructura de la vista y lógica JavaScript)
*   [style.css](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/divisas/style.css) (Estilos CSS)

---

### A. Estructura HTML (`index.html`)

El HTML define un contenedor tipo tarjeta (`.contenedor`) con los campos de entrada de datos: cantidad numérica, selección de moneda en menú desplegable, selector de fecha nativo del navegador, un botón para desencadenar el cálculo y un panel inferior para el resultado.

```html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Conversor de Divisas</title>
    <link rel="stylesheet" href="style.css">
    <a href="../temperatura/index.html">Tarjeta meteorológica</a>
</head>
<body>
    <h1>Conversor de Divisas</h1>

    <div class="contenedor">
        <div class="campo">
            <label for="cantidad">Cantidad:</label>
            <input type="number" id="cantidad" placeholder="Ej: 100" value="1">
        </div>

        <div class="campo">
            <label for="moneda">Moneda de origen:</label>
            <select id="moneda">
                <option value="">Cargando monedas...</option>
            </select>
        </div>

        <div class="campo">
            <label for="fecha">Fecha de cotización:</label>
            <input type="date" id="fecha">
        </div>

        <button id="btn-convertir">Convertir a EUR</button>

        <div id="resultado"></div>
    </div>
...
```

---

### B. Diccionario y Lógica en JavaScript (`index.html`)

El script implementa tres fases: definición del diccionario, inicialización asíncrona de inputs y cálculo de la conversión.

#### 1. Diccionario de Nombres de Divisas (`nombresMonedas`)
Para mejorar la usabilidad, el JS asocia los códigos ISO 4217 (USD, GBP, JPY...) con su descripción completa en español (ej. `'Dólar Estadounidense'`, `'Yen Japonés'`).

#### 2. Carga y Preparación de Filtros (`cargarMonedas()`)
Consulta al API y formatea las fechas en cadenas compatibles con el selector de fecha nativo del HTML (`YYYY-MM-DD`).
*   Filtra los códigos de divisas descartando `EUR` (puesto que es la moneda base destino).
*   Configura el atributo `min` del input de tipo fecha con la cotización más antigua disponible en base de datos, y el `max` y `value` con la cotización más reciente.

```javascript
const URL_API = 'http://localhost:1880/api/divisas';
let registrosDivisas = [];

function cargarMonedas() {
    fetch(URL_API)
        .then(res => res.json())
        .then(registros => {
            // Guardar registros con fecha en formato YYYY-MM-DD
            registrosDivisas = registros.map(r => {
                const dateObj = new Date(r.fecha);
                const year = dateObj.getFullYear();
                const month = String(dateObj.getMonth() + 1).padStart(2, '0');
                const day = String(dateObj.getDate()).padStart(2, '0');
                return {
                    ...r,
                    fechaFormato: `${year}-${month}-${day}`
                };
            });

            // Extraer códigos de divisas únicos sin incluir EUR, y ordenarlos
            const codigos = [...new Set(registrosDivisas.map(r => r.codigo))].filter(m => m !== 'EUR').sort();
            const select = document.getElementById('moneda');
            select.innerHTML = '';
            
            // Poblar menú desplegable de monedas
            codigos.forEach(codigo => {
                const option = document.createElement('option');
                option.value = codigo;
                const nombre = nombresMonedas[codigo];
                option.textContent = nombre ? `${codigo} - (${nombre})` : codigo;
                select.appendChild(option);
            });

            // Configurar fechas límites disponibles en el input date
            const fechas = registrosDivisas.map(r => r.fechaFormato).sort();
            if (fechas.length > 0) {
                const inputFecha = document.getElementById('fecha');
                inputFecha.min = fechas[0];
                inputFecha.max = fechas[fechas.length - 1];
                inputFecha.value = fechas[fechas.length - 1]; // Por defecto la más reciente
            }
        });
}
```

#### 3. Lógica de Conversión (`convertirDivisa()`)
Busca en el array de datos la fila coincidente con la divisa y fecha seleccionadas.
*   Si no hay registro para esa combinación, busca todas las fechas en las que *sí* hay cotizaciones de esa divisa concreta y se las muestra al usuario.
*   Si existe registro y el valor es válido, divide la cantidad ingresada entre el valor de la cotización consolidada (`registro.media`).

```javascript
function convertirDivisa() {
    const cantidad = document.getElementById('cantidad').value;
    const moneda = document.getElementById('moneda').value;
    const fechaSeleccionada = document.getElementById('fecha').value;

    // Buscar coincidencia exacta
    const registro = registrosDivisas.find(r => r.codigo === moneda && r.fechaFormato === fechaSeleccionada);

    if (!registro) {
        // Lógica de Fallback: Encontrar fechas alternativas de cotización
        const registrosMoneda = registrosDivisas.filter(r => r.codigo === moneda);
        if (registrosMoneda.length > 0) {
            const fechasDisponibles = [...new Set(registrosMoneda.map(r => r.fechaFormato))].sort();
            document.getElementById('resultado').innerHTML = `
                <span style="color: red;">No hay cotización para esa fecha.</span><br>
                Fechas disponibles: <br>${fechasDisponibles.join('<br>')}`;
        } else {
            document.getElementById('resultado').innerText = 'No hay datos de conversión';
        }
        return;
    }

    if (registro.media > 0) {
        // Cálculo matemático
        const total = (cantidad / registro.media).toFixed(2);
        const fechaLocal = new Date(registro.fecha).toLocaleDateString();
        
        // Renderización del resultado
        document.getElementById('resultado').innerHTML = `
            ${cantidad} ${moneda} = ${total} EUR<br>
            <small>Fecha de cotización: ${fechaLocal}<br>
            APIs consultadas en origen: ${registro.num_apis || 0}</small>
        `;
    } else {
        document.getElementById('resultado').innerText = 'No hay datos de conversión válidos';
    }
}
```

> [!NOTE]
> *Nota Matemática:* El cálculo `cantidad / registro.media` asume que la cotización es expresada en **unidades de moneda extranjera por 1 EUR** (ej. 1.09 USD por EUR). Debido al cálculo unificado realizado en la fase de backend en la Práctica 1 (donde se promedian directamente tasas directas e inversas), el valor almacenado es un promedio que asume esa conversión.

---

### C. Diseño de Estilos (`style.css`)

El diseño del conversor simula una tarjeta compacta moderna:

```css
body {
    display: flex;
    flex-direction: column;
    align-items: center;
    font-family: sans-serif;
    margin-top: 50px;
}

.contenedor {
    border: 1px solid black;
    padding: 20px;
    border-radius: 5px;
    display: flex;
    flex-direction: column;
    gap: 15px; /* Separación uniforme entre campos */
    width: 360px;
}

.campo {
    display: flex;
    flex-direction: column;
    gap: 5px; /* Distancia entre label e input */
}

input, select, button {
    padding: 8px;
    font-size: 16px;
}

#resultado {
    margin-top: 15px;
    font-weight: bold;
    text-align: center;
}
```
