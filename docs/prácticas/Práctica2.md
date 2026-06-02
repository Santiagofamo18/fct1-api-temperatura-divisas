# Integración de datos, APIs y automatización (Parte 2)

Este documento contiene la descripción y especificaciones de la segunda parte del proyecto. El objetivo es conectar los datos almacenados en la primera fase con una interfaz de usuario interactiva para permitir su visualización. Se utilizarán tecnologías estándar del navegador para la comunicación cliente-servidor directa sin frameworks de desarrollo frontend complejos.

---

## 1. Objetivos de aprendizaje

El alumno trabajará los siguientes conceptos de desarrollo web:

*   Exposición y publicación de endpoints HTTP (APIs REST) desde Node-RED.
*   Consumo de servicios propios asíncronos mediante JavaScript nativo (Fetch API).
*   Manipulación dinámica del DOM (Document Object Model) para actualizar la interfaz.
*   Maquetación web y estilos mediante lenguaje CSS básico.

---

## 2. Nivel A: Visualización de datos meteorológicos

Consiste en crear una interfaz visual para presentar las temperaturas guardadas en el histórico.

*   **Backend:** Configurar endpoints REST en Node-RED para consultar la base de datos y devolver los datos de clima en formato JSON con cabeceras CORS.
*   **Frontend:** Crear una estructura HTML con una tabla que organice los datos meteorológicos.
*   **Lógica asíncrona:** JavaScript debe llamar a la API cada 15 segundos para refrescar los datos sin recargar la página.

---

## 3. Nivel B: Interfaz del conversor de divisas

Consiste en desarrollar un formulario interactivo para convertir cotizaciones de divisas extranjeras a Euros.

*   **Estructura del formulario:** Un campo numérico para la cantidad, un menú desplegable de monedas y un selector de fecha del calendario.
*   **Lógica matemática:** JavaScript debe buscar la tasa de cotización guardada correspondiente a la fecha y realizar la conversión.
*   **Funciones adicionales:** Se valorará la opción de seleccionar de forma dinámica la divisa de origen y de destino, así como realizar la conversión en ambos sentidos.