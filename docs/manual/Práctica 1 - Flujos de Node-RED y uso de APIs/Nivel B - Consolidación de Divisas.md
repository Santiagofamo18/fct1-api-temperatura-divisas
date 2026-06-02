# Guía Paso a Paso: Práctica 1 - Nivel B (Consolidación de Divisas)

Este documento detalla la implementación del **Nivel B** de la Práctica 1. El objetivo es recopilar tipos de cambio de divisas de forma simultánea desde tres APIs públicas diferentes, normalizar los datos a una base común (Euro - EUR), calcular la media de cotización diaria para cada divisa, y almacenar el histórico consolidado en una base de datos **PostgreSQL**.

---

## 1. Origen de las APIs de Divisas

Para asegurar la redundancia y permitir la consolidación, el sistema consulta tres fuentes financieras externas:

1.  **Frankfurter API**:
    *   **Endpoint:** `https://api.frankfurter.dev/v2/rates?base=EUR`
    *   **Descripción:** Servicio libre y abierto que rastrea los tipos de cambio de referencia publicados por el Banco Central Europeo (BCE).
    *   **Base nativa:** Euro (`EUR`).
2.  **AwesomeAPI**:
    *   **Endpoint:** `https://economia.awesomeapi.com.br/json/all`
    *   **Descripción:** API brasileña que proporciona cotizaciones en tiempo real para múltiples monedas globales.
    *   **Base nativa:** Real Brasileño (`BRL`).
3.  **NBP API (National Bank of Poland)**:
    *   **Endpoint:** `http://api.nbp.pl/api/exchangerates/tables/a/?format=json`
    *   **Descripción:** Servicio del Banco Nacional de Polonia que publica diariamente la tabla A de tipos de cambio oficiales.
    *   **Base nativa:** Zloty Polaco (`PLN`).

---

## 2. Estructura y Conexiones del Flujo en Node-RED

El flujo está ubicado en la pestaña **Flow 2** y está diseñado para ejecutar las peticiones HTTP de forma paralela antes de consolidar la información.

```mermaid
graph TD
    Cron[Cronplus: Trigger 12:00] --> HTTP_Frank[HTTP Request: Frankfurter]
    Cron --> HTTP_Awesome[HTTP Request: AwesomeAPI]
    Cron --> HTTP_NBP[HTTP Request: NBP API]

    HTTP_Frank --> Norm_Frank[Function: Normalizar Frankfurter]
    HTTP_Awesome --> Norm_Awesome[Function: Normalizar AwesomeAPI]
    HTTP_NBP --> Norm_NBP[Function: Normalizar NBP]

    Norm_Frank --> Join[Join: Esperar 3 Mensajes]
    Norm_Awesome --> Join
    Norm_NBP --> Join

    Join --> Media[Function: Calcular media]
    Media --> Prep[Function: preparar query]
    Prep --> DB[PostgreSQL Insert]
```

---

## 3. Configuración de los Nodos e Instrucciones JavaScript

### Paso 1: Nodo Cronplus (`cronplus`)
*   **ID:** `b3c46703ac68d1ee`
*   **Propósito:** Planificador horaria avanzado que inicia la consulta de divisas.
*   **Configuración:** Expresión Cron `0 0 12 * * *` (se ejecuta diariamente a las 12:00:00 del mediodía). Inicia las tres consultas HTTP en paralelo.

---

### Paso 2: Nodos de Petición HTTP e Ingesta de Datos

#### A. Frankfurter API
*   **ID:** `ddefa646ee35d443` | **Método:** `GET` | **Retorno:** Objeto JSON (`obj`)

#### B. AwesomeAPI
*   **ID:** `682e74649b046e1d` | **Método:** `GET` | **Retorno:** Texto plano (`txt`) *(Se parsea manualmente en la función)*

#### C. NBP API
*   **ID:** `9744d474e98d2f8a` | **Método:** `GET` | **Retorno:** Texto plano (`txt`) *(Se parsea manualmente en la función)*

---

### Paso 3: Normalización de Datos a Base EUR (Nodos Function)

Cada API devuelve los tipos de cambio en una moneda base y estructura distintas. Es necesario transformar todas las respuestas a una estructura homogénea: un array de objetos con formato `{ fecha_api, codigo, valor }`.

#### A. Función "Normalizar Frankfurter" (`8ced32369867c26f`)
La API de Frankfurter es procesada asumiendo un formato de array de tipos de cambio. Añade el Euro como referencia estática `1.0`.
```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!Array.isArray(data) || data.length === 0) { node.error("Respuesta Frankfurter vacía o inválida"); return null; }

const resultado = data.map(item => ({
    fecha_api: item.date,
    codigo: item.quote,
    valor: parseFloat(item.rate)
}));

// Añadir la propia divisa base (EUR) con valor 1.0
const fechas = [...new Set(data.map(item => item.date))];
fechas.forEach(f => {
    resultado.push({
        fecha_api: f,
        codigo: "EUR",
        valor: 1.000000
    });
});

msg.payload = resultado;
return msg;
```

#### B. Función "Normalizar AWESOMEAPI" (`f1cf944ef5bc9cf4`)
AwesomeAPI devuelve tipos de cambio con base en el Real Brasileño (`BRL`). Para cambiar la base a `EUR`, se realiza una regla de tres utilizando la cotización del Euro en BRL (`brlPorEur`):
$$\text{Valor en base EUR} = \frac{\text{BRL por EUR}}{\text{BRL por Divisa}}$$
```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!data || typeof data !== "object") { msg.payload = []; return msg; }

const eurEntry = data["EUR"];
if (!eurEntry) { node.error("No se encontró EUR en la respuesta de AwesomeAPI"); return null; }
const brlPorEur = parseFloat(eurEntry.bid);
const fechaApi = eurEntry.create_date ? eurEntry.create_date.split(" ")[0] : null;

msg.payload = Object.entries(data)
    .filter(([key]) => key !== "USDT") // Ignora USDT
    .map(([key, item]) => {
        const brlPorMoneda = parseFloat(item.bid);
        const valorEnBaseEur = brlPorMoneda !== 0 ? parseFloat((brlPorEur / brlPorMoneda).toFixed(6)) : 0;
        return {
            fecha_api: fechaApi,
            codigo: item.code,
            valor: valorEnBaseEur
        };
    });

return msg;
```

#### C. Función "Normalizar NPB" (`6fbdbfbbe2831cd1`)
El Banco Nacional de Polonia devuelve los datos en base Zloty (`PLN`). Para normalizarlo, el código realiza el cálculo:
$$\text{Valor} = \frac{\text{PLN por Divisa}}{\text{PLN por EUR}}$$
> [!NOTE]
> *Nota de Análisis de Flujo:* Esta división genera el valor en **EUR por unidad de Divisa** (ej. cuántos Euros vale un Dólar, resultando en `~0.93`). Las normalizaciones de Frankfurter y AwesomeAPI generan el recíproco (**Divisas por cada 1 EUR**, ej. cuántos Dólares vale un Euro, resultando en `~1.09`). Esta diferencia debe tenerse en cuenta en el consumo del frontend.

```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!Array.isArray(data) || data.length === 0) { node.error("Respuesta NBP inválida"); return null; }

const tabla = data[0];
const fecha = tabla.effectiveDate;
const rates = tabla.rates;
if (!Array.isArray(rates)) { node.error("No se encontró rates en NBP"); return null; }

const euroData = rates.find(r => r.code === "EUR");
if (!euroData) { node.error("No se encontró EUR en NBP"); return null; }
const valorEuroEnPLN = parseFloat(euroData.mid);

msg.payload = rates.map(item => ({
    fecha_api: fecha,
    codigo: item.code,
    valor: parseFloat((parseFloat(item.mid) / valorEuroEnPLN).toFixed(6))
}));
return msg;
```

---

### Paso 4: Sincronización y Consolidación

#### Nodo Join (`cea91b6c43da1d98`)
*   **Propósito:** Reunir los arrays de datos normalizados de las tres fuentes independientes.
*   **Configuración:** Modo `custom`. Agrupa los payloads de entrada en un `array`. Espera exactamente **3 mensajes** (`count: 3`) antes de emitir, o un tiempo límite de **5 segundos** (`timeout: 5`).

#### Función "Calcular media" (`60896ca08ab90c74`)
Acepta el array combinado de lecturas de las 3 APIs, filtra por la fecha actual del sistema, y calcula la media aritmética para cada divisa disponible.
```javascript
const todasLasLecturas = msg.payload.flat();
const d = new Date();
const hoy = [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-');
const lecturasFiltradas = todasLasLecturas.filter(l => l.fecha_api === hoy);

if (lecturasFiltradas.length === 0) {
    node.warn("Ninguna API ha proporcionado datos para la fecha de hoy: " + hoy);
    return null;
}

// Agrupamiento por código de moneda
const agrupadoPorMoneda = {};
lecturasFiltradas.forEach(lectura => {
    const cod = lectura.codigo;
    if (!agrupadoPorMoneda[cod]) {
        agrupadoPorMoneda[cod] = { codigo: cod, valores: [] };
    }
    agrupadoPorMoneda[cod].valores.push(lectura.valor);
});

// Cálculo de la media
const resultadoFinal = [];
Object.keys(agrupadoPorMoneda).forEach(cod => {
    const info = agrupadoPorMoneda[cod];
    const numApis = info.valores.length;
    const sumaValores = info.valores.reduce((acc, v) => acc + v, 0);
    const media = sumaValores / numApis;

    resultadoFinal.push({
        fecha_api: hoy,
        codigo: cod,
        media: parseFloat(media.toFixed(6)),
        num_apis: numApis
    });
});

msg.payload = resultadoFinal;
return msg;
```

#### Función "preparar query" (`717664020bebb4e6`)
Convierte el array de divisas procesadas a un string JSON para ser enviado en bloque como un único parámetro de consulta a la base de datos PostgreSQL, minimizando la latencia de red.
```javascript
const monedasProcesadas = msg.payload;
if (!monedasProcesadas || monedasProcesadas.length === 0) {
    node.warn("No hay datos de divisas para procesar.");
    return null;
}
const jsonString = JSON.stringify(monedasProcesadas);
msg.params = [jsonString];
return msg;
```

---

### Paso 5: Almacenamiento en Base de Datos

#### Nodo PostgreSQL (`c5c8f1182c2cce7d`)
*   **Propósito:** Insertar en bloque (*bulk insert*) utilizando el parser JSON nativo de PostgreSQL.
*   **Sentencia SQL (Query):**
    ```sql
    INSERT INTO divisas (fecha, codigo, media, num_apis)
    SELECT fecha_api::DATE, codigo, media, num_apis
    FROM json_to_recordset($1::json) AS x(
        fecha_api TEXT, 
        codigo VARCHAR(10), 
        media NUMERIC(20,6), 
        num_apis SMALLINT
    )
    ON CONFLICT (fecha, codigo) 
    DO UPDATE SET 
        media = EXCLUDED.media,
        num_apis = EXCLUDED.num_apis;
    ```
    *   `json_to_recordset($1::json)`: Desestructura la cadena JSON de parámetros en una tabla virtual SQL.
    *   `ON CONFLICT (fecha, codigo)`: Cláusula de **UPSERT**. Si ya existe un registro guardado para esa fecha y divisa específica, actualiza la media y el número de APIs sin duplicar la fila.

---

## 4. Estructura de la Tabla en la Base de Datos

La tabla `divisas` almacena el histórico diario consolidado:

| Campo | Tipo de Datos | Descripción | Restricciones |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | Identificador único secuencial | `PRIMARY KEY` |
| `fecha` | `DATE` | Fecha de la cotización consolidada | `UNIQUE` (junto con codigo) |
| `codigo` | `VARCHAR(10)` | Código ISO 4217 de la moneda (USD, GBP, etc.) | `UNIQUE` (junto con fecha) |
| `media` | `NUMERIC(20,6)` | Valor medio calculado entre las APIs | - |
| `num_apis` | `SMALLINT` | Número de APIs que aportaron datos válidos (1 a 3) | - |

> [!IMPORTANT]
> Para garantizar el funcionamiento correcto de la cláusula `ON CONFLICT (fecha, codigo)`, la tabla debe contar con una clave única compuesta:
> ```sql
> ALTER TABLE divisas ADD CONSTRAINT unique_fecha_codigo UNIQUE (fecha, codigo);
> ```
