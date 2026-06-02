# Guía del Nivel B: Conversor de divisas interactivo

Este documento detalla la implementación del Nivel B de la segunda práctica. El objetivo es configurar una API en Node-RED para obtener el histórico de cotizaciones unificadas de divisas, y desarrollar un frontend con HTML, CSS y JavaScript para realizar conversiones de tipo de cambio basadas en la fecha y divisa seleccionadas.

---

## 1. Configuración de la API en Node-RED

El backend sirve las cotizaciones consolidadas almacenadas a través de un endpoint HTTP GET:

```mermaid
graph LR
    In[HTTP In: GET /api/divisas] --> DB[PostgreSQL: Leer Divisas]
    DB --> Out[HTTP Response: JSON + CORS]
```

1.  **Nodo HTTP Input (`GET /api/divisas`)**: Escucha peticiones en la dirección `http://localhost:1880/api/divisas`.
2.  **Nodo PostgreSQL (`PostgreSQL Read Divisas`)**: Ejecuta la consulta SQL para leer el histórico de tipos de cambio:
    ```sql
    SELECT id, fecha, codigo, media, num_apis 
    FROM divisas 
    ORDER BY fecha DESC;
    ```
3.  **Nodo HTTP Response (`Send JSON Divisas`)**: Devuelve el resultado y añade las cabeceras `content-type: application/json` y `Access-Control-Allow-Origin: *`.

---

## 2. Desarrollo de la interfaz de usuario

El código fuente del conversor está ubicado en la carpeta [divisas/](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/divisas/).

### Estructura HTML (`index.html`)

Define los campos de entrada de la tarjeta de conversión: cantidad numérica, selección de moneda, selector de fecha nativo y botón de confirmación.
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

### Lógica JavaScript (`index.html`)

El script consulta la API para inicializar las opciones de filtrado y ejecuta la lógica matemática del cálculo del cambio.

#### Carga inicial y filtros (`cargarMonedas()`)
Obtiene el listado del endpoint, formatea los datos y configura dinámicamente las fechas de cotización permitidas en el calendario:
```javascript
const URL_API = 'http://localhost:1880/api/divisas';
let registrosDivisas = [];

function cargarMonedas() {
    fetch(URL_API)
        .then(res => res.json())
        .then(registros => {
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

            const codigos = [...new Set(registrosDivisas.map(r => r.codigo))].filter(m => m !== 'EUR').sort();
            const select = document.getElementById('moneda');
            select.innerHTML = '';
            
            codigos.forEach(codigo => {
                const option = document.createElement('option');
                option.value = codigo;
                const nombre = nombresMonedas[codigo];
                option.textContent = nombre ? `${codigo} - (${nombre})` : codigo;
                select.appendChild(option);
            });

            const fechas = registrosDivisas.map(r => r.fechaFormato).sort();
            if (fechas.length > 0) {
                const inputFecha = document.getElementById('fecha');
                inputFecha.min = fechas[0];
                inputFecha.max = fechas[fechas.length - 1];
                inputFecha.value = fechas[fechas.length - 1]; // Selecciona la fecha más reciente por defecto
            }
        });
}
```

#### Lógica del cálculo (`convertirDivisa()`)
Busca el tipo de cambio coincidente. Si no existe cotización para la fecha seleccionada, filtra la lista de registros por divisa para mostrar al usuario los días del histórico que sí contienen datos válidos:
```javascript
function convertirDivisa() {
    const cantidad = document.getElementById('cantidad').value;
    const moneda = document.getElementById('moneda').value;
    const fechaSeleccionada = document.getElementById('fecha').value;

    const registro = registrosDivisas.find(r => r.codigo === moneda && r.fechaFormato === fechaSeleccionada);

    if (!registro) {
        const registrosMoneda = registrosDivisas.filter(r => r.codigo === moneda);
        if (registrosMoneda.length > 0) {
            const fechasDisponibles = [...new Set(registrosMoneda.map(r => r.fechaFormato))].sort();
            document.getElementById('resultado').innerHTML = `
                <span style="color: red;">No hay cotización para esa fecha.</span><br>
                Fechas disponibles: <br>${fechasDisponibles.join('<br>')}`;
        } else {
            document.getElementById('resultado').innerText = 'Sin datos de cotización';
        }
        return;
    }

    if (registro.media > 0) {
        const total = (cantidad / registro.media).toFixed(2);
        const fechaLocal = new Date(registro.fecha).toLocaleDateString();
        
        document.getElementById('resultado').innerHTML = `
            ${cantidad} ${moneda} = ${total} EUR<br>
            <small>Fecha de cotización: ${fechaLocal}<br>
            APIs consultadas en origen: ${registro.num_apis || 0}</small>
        `;
    } else {
        document.getElementById('resultado').innerText = 'Datos de cotización inválidos';
    }
}
```
> [!NOTE]
> La cantidad se divide entre la media del registro. Esta operación asume que la cotización se almacena expresada en unidades de moneda extranjera equivalentes a un Euro (EUR).

### Diseño CSS (`style.css`)
Define los estilos visuales para centrar los elementos de la tarjeta en pantalla:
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
    gap: 15px;
    width: 360px;
}

.campo {
    display: flex;
    flex-direction: column;
    gap: 5px;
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
