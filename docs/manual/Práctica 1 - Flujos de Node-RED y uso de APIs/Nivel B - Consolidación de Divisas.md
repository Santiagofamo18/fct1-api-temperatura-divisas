# Guía del Nivel B: Consolidación de divisas

Este documento detalla la implementación del Nivel B de la primera práctica. El objetivo es recopilar tipos de cambio de divisas desde tres APIs externas independientes, convertir los valores a la moneda común Euro (EUR), calcular la media de cotización diaria y almacenar el histórico en una base de datos PostgreSQL.

---

## 1. APIs financieras utilizadas

El sistema realiza consultas paralelas a tres fuentes de datos externas para garantizar la redundancia de la información:

1.  **Frankfurter API**:
    *   `https://api.frankfurter.dev/v2/rates?base=EUR`
    *   Servicio libre con cotizaciones publicadas por el Banco Central Europeo (BCE). Moneda base: Euro (`EUR`).
2.  **AwesomeAPI**:
    *   `https://economia.awesomeapi.com.br/json/all`
    *   Proporciona cotizaciones globales de divisas. Moneda base: Real Brasileño (`BRL`).
3.  **NBP API (Banco Nacional de Polonia)**:
    *   `http://api.nbp.pl/api/exchangerates/tables/a/?format=json`
    *   Servicio oficial de cambio de divisas de Polonia. Moneda base: Zloty Polaco (`PLN`).

---

## 2. Diagrama del flujo en Node-RED

Las peticiones HTTP se ejecutan de forma paralela en la pestaña Flow 2 antes de la consolidación de datos.

```mermaid
graph TD
    Cron[Cronplus: Ejecución a las 12:00] --> HTTP_Frank[HTTP Request: Frankfurter]
    Cron --> HTTP_Awesome[HTTP Request: AwesomeAPI]
    Cron --> HTTP_NBP[HTTP Request: NBP API]

    HTTP_Frank --> Norm_Frank[Función: Normalizar Frankfurter]
    HTTP_Awesome --> Norm_Awesome[Función: Normalizar AwesomeAPI]
    HTTP_NBP --> Norm_NBP[Función: Normalizar NBP]

    Norm_Frank --> Join[Join: Agrupar 3 mensajes]
    Norm_Awesome --> Join
    Norm_NBP --> Join

    Join --> Media[Función: Calcular media]
    Media --> Prep[Función: Preparar query]
    Prep --> DB[PostgreSQL: Inserción de datos]
```

---

## 3. Configuración detallada de nodos e instrucciones JavaScript

### Paso 1: Nodo cronplus (`cronplus`)
Planificador de tareas configurado con la expresión cron `0 0 12 * * *`. Lanza las tres llamadas HTTP de forma paralela a las 12:00:00 del mediodía.

---

### Paso 2: Nodos de petición HTTP
Tres nodos estándar `http request` con el método `GET`. La API de Frankfurter devuelve un objeto JSON directamente, mientras que las otras dos devuelven texto plano que se procesa en el siguiente paso.

---

### Paso 3: Funciones de normalización a base Euro (EUR)

Cada API devuelve los datos estructurados bajo un formato diferente. Se transforma la salida de cada consulta a un array de objetos estandarizados con la estructura `{ fecha_api, codigo, valor }`.

#### A. Normalizar Frankfurter
Mapea la respuesta asumiendo que los datos ya están en base Euro, y añade esta divisa como registro de referencia con valor `1.0`:
```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!Array.isArray(data) || data.length === 0) { node.error("Respuesta Frankfurter vacía"); return null; }

const resultado = data.map(item => ({
    fecha_api: item.date,
    codigo: item.quote,
    valor: parseFloat(item.rate)
}));

const fechas = [...new Set(data.map(item => item.date))];
fechas.forEach(f => {
    resultado.push({
        fecha_api: f,
        codigo: "EUR",
        valor: 1.0
    });
});

msg.payload = resultado;
return msg;
```

#### B. Normalizar AwesomeAPI
AwesomeAPI devuelve las cotizaciones en base al Real Brasileño (`BRL`). Para convertir el valor a base Euro (`EUR`), se divide la cotización del Euro en BRL entre la cotización de la otra divisa en BRL:
```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!data || typeof data !== "object") { msg.payload = []; return msg; }

const eurEntry = data["EUR"];
if (!eurEntry) { node.error("EUR no encontrado en la respuesta"); return null; }
const brlPorEur = parseFloat(eurEntry.bid);
const fechaApi = eurEntry.create_date ? eurEntry.create_date.split(" ")[0] : null;

msg.payload = Object.entries(data)
    .filter(([key]) => key !== "USDT")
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

#### C. Normalizar NBP
El banco polaco publica las cotizaciones en base Zloty (`PLN`). Para cambiar la base a euros, se divide el valor de la divisa en PLN entre el valor del Euro en PLN.
> [!NOTE]
> Esta operación calcula el recíproco respecto a las funciones de Frankfurter y AwesomeAPI. Estos dos servicios devuelven unidades de divisa extranjera por cada Euro, mientras que el cálculo de NBP genera el valor de la divisa expresado en Euros por unidad.

```javascript
let data = msg.payload;
if (typeof data === "string") {
    try { data = JSON.parse(data); } catch (e) { node.error(e.message); return null; }
}
if (!Array.isArray(data) || data.length === 0) { node.error("Respuesta NBP inválida"); return null; }

const tabla = data[0];
const fecha = tabla.effectiveDate;
const rates = tabla.rates;
if (!Array.isArray(rates)) { node.error("Rates no encontrado"); return null; }

const euroData = rates.find(r => r.code === "EUR");
if (!euroData) { node.error("Euro no encontrado"); return null; }
const valorEuroEnPLN = parseFloat(euroData.mid);

msg.payload = rates.map(item => ({
    fecha_api: fecha,
    codigo: item.code,
    valor: parseFloat((parseFloat(item.mid) / valorEuroEnPLN).toFixed(6))
}));
return msg;
```

---

### Paso 4: Sincronización y consolidación de medias

#### Nodo Join
Agrupa los mensajes de normalización recibidos desde los tres nodos previos en un único array. Está configurado para esperar exactamente **3 mensajes** o ejecutar un tiempo límite de **5 segundos**.

#### Función "Calcular media"
Combina los arrays y filtra los registros por la fecha del sistema actual. Después, calcula la media aritmética para cada código de divisa:
```javascript
const todasLasLecturas = msg.payload.flat();
const d = new Date();
const hoy = [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-');
const lecturasFiltradas = todasLasLecturas.filter(l => l.fecha_api === hoy);

if (lecturasFiltradas.length === 0) {
    node.warn("Sin lecturas de divisas para hoy: " + hoy);
    return null;
}

const agrupadoPorMoneda = {};
lecturasFiltradas.forEach(lectura => {
    const cod = lectura.codigo;
    if (!agrupadoPorMoneda[cod]) {
        agrupadoPorMoneda[cod] = { codigo: cod, valores: [] };
    }
    agrupadoPorMoneda[cod].valores.push(lectura.valor);
});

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

#### Función "preparar query"
Serializa el array resultante a un string en formato JSON. Esta cadena se utiliza como parámetro único en el nodo de base de datos para realizar la escritura masiva de datos:
```javascript
const monedasProcesadas = msg.payload;
if (!monedasProcesadas || monedasProcesadas.length === 0) {
    node.warn("No hay datos para procesar");
    return null;
}
msg.params = [JSON.stringify(monedasProcesadas)];
return msg;
```

---

### Paso 5: Almacenamiento en la base de datos
El nodo de PostgreSQL lee la cadena JSON recibida y realiza una inserción masiva a través de la función nativa `json_to_recordset`. Si la fecha y el código de divisa ya existen, actualiza los valores de media y el número de APIs consultadas mediante un bloque `DO UPDATE`:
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

---

## 4. Estructura de la tabla divisas

| Campo | Tipo de datos | Descripción | Restricciones |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | Identificador único autoincremental | `PRIMARY KEY` |
| `fecha` | `DATE` | Fecha de registro del tipo de cambio | Clave compuesta única |
| `codigo` | `VARCHAR(10)` | Código ISO 4217 de la divisa | Clave compuesta única |
| `media` | `NUMERIC(20,6)` | Valor medio calculado de cotización | - |
| `num_apis` | `SMALLINT` | Cantidad de APIs con datos válidos | - |

> [!IMPORTANT]
> La tabla debe contar con una clave única compuesta para el correcto funcionamiento de la instrucción `ON CONFLICT`:
> `ALTER TABLE divisas ADD CONSTRAINT unique_fecha_codigo UNIQUE (fecha, codigo);`
