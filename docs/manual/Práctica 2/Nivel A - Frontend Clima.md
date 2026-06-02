# Guía del Nivel A: Visualización del clima en frontend

Este documento detalla la implementación del Nivel A de la segunda práctica. El objetivo es configurar una API en Node-RED para leer los datos climatológicos almacenados en PostgreSQL, y desarrollar una interfaz web estática con HTML, CSS y JavaScript nativo para actualizar la tabla del navegador de manera asíncrona.

---

## 1. Configuración de la API en Node-RED

Node-RED actúa como servidor de datos y expone un endpoint REST de consulta:

```mermaid
graph LR
    In[HTTP In: GET /api/clima] --> DB[PostgreSQL: Leer Clima]
    DB --> Out[HTTP Response: JSON + CORS]
```

1.  **Nodo HTTP Input (`GET /api/clima`)**: Escucha peticiones externas en la URL `http://localhost:1880/api/clima`.
2.  **Nodo PostgreSQL (`PostgreSQL Read`)**: Ejecuta la consulta SQL para obtener las 20 lecturas más recientes de la base de datos:
    ```sql
    SELECT id, temperatura, fecha_hora, localizacion 
    FROM clima 
    ORDER BY fecha_hora DESC 
    LIMIT 20;
    ```
3.  **Nodo HTTP Response (`Send JSON Data`)**: Devuelve las filas obtenidas en formato JSON. Se deben configurar las siguientes cabeceras en el nodo:
    *   `content-type`: `application/json`
    *   `Access-Control-Allow-Origin`: `*` (permite que la página web local consuma el endpoint evitando el bloqueo de seguridad CORS del navegador).

---

## 2. Desarrollo de la interfaz de usuario

El código fuente de la aplicación se ubica en el directorio [temperatura/](file:///C:/Users/sfalquet/Documents/PracticasFP-vue/manual/temperatura/).

### Estructura HTML (`index.html`)

Define una tabla para estructurar y presentar los registros del clima en pantalla.
```html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Visor de Clima</title>
    <link rel="stylesheet" href="style.css">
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
            <tr>
                <td colspan="3">Esperando datos de Node-RED...</td>
            </tr>
        </tbody>
    </table>
...
```

### Lógica JavaScript (`index.html`)

Realiza peticiones asíncronas HTTP al backend cada 15 segundos y modifica el contenido de la tabla de forma dinámica.
```javascript
const URL_API = 'http://localhost:1880/api/clima';

function obtenerClima() {
    fetch(URL_API)
        .then(res => res.json())
        .then(registros => {
            const tbody = document.querySelector('#tabla-clima tbody');
            tbody.innerHTML = ''; 

            // Carga de la lectura más antigua de las 20 devueltas
            const ultimoDato = registros[registros.length - 1];

            if (ultimoDato) {
                const tr = document.createElement('tr');
                const fechaLocal = new Date(ultimoDato.fecha_hora).toLocaleDateString();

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

obtenerClima();
setInterval(obtenerClima, 15000);
```
> [!WARNING]
> La base de datos devuelve los registros ordenados por fecha descendente. La posición `registros[0]` representa el dato meteorológico más reciente del histórico, mientras que `registros[registros.length - 1]` selecciona el más antiguo de los 20 devueltos por la consulta. Se debe utilizar el índice `0` para visualizar la última temperatura guardada en el sistema.

### Estilos CSS (`style.css`)
Aplica reglas de estilo básicas para centrar la visualización y definir los bordes de la tabla:
```css
body {
    display: flex;
    flex-direction: column;
    align-items: center;
    font-family: sans-serif;
    margin-top: 50px;
}

table, th, td {
    border: 1px solid black;
    border-collapse: collapse;
}

th, td {
    padding: 10px;
    text-align: left;
}
```
