# INTEGRACIÓN DE DATOS, APIS Y AUTOMATIZACIÓN. PARTE 2

## 1. INTRODUCCIÓN GENERAL, CONTEXTO Y OBJETIVOS

### Introducción general
Esta segunda parte de las prácticas está diseñada para conectar el procesamiento y la automatización de datos obtenidos en la fase anterior con una interfaz de usuario visual. 

En entornos profesionales, los datos estructurados y procesados carecen de valor si los usuarios finales o los operadores de un sistema no pueden visualizarlos e interactuar con ellos de forma intuitiva. Por ello, el desarrollo frontend se convierte en la pieza clave para comunicar el "backend" (orquestado en este caso por Node-RED) con el cliente final.

El objetivo de esta fase no es la creación de aplicaciones complejas con frameworks avanzados o entornos de servidor en NodeJS, sino comprender cómo se establece una comunicación cliente-servidor real y directa utilizando tecnologías web básicas y accesibles.

### Contexto y motivación del proyecto
En sistemas reales es habitual encontrarse con situaciones como:
* La necesidad de exponer datos dinámicos mediante endpoints HTTP sencillos y seguros.
* El consumo de servicios propios en tiempo real desde el navegador del cliente sin recargar la página.
* La representación visual de datos numéricos o estados de sensores de forma amigable para el usuario.
* La separación clara de responsabilidades entre el servidor que sirve/procesa los datos y el cliente que los visualiza.

El reto en esta etapa consiste en aprender a conectar ambas partes de forma fluida, asegurando que el flujo de información desde la API hasta la pantalla sea inmediato y coerente.

### Objetivo formativo
A través de esta segunda parte, el alumnado trabajará conceptos como:
* Creación y publicación de endpoints HTTP (APIs) desde Node-RED.
* Consumo de recursos y APIs propias utilizando JavaScript en el navegador (Fetch API).
* Manipulación dinámica del DOM (Document Object Model) para actualizar la interfaz con datos reales.
* Estructuración básica de un cliente web mediante HTML y CSS.
* Comprensión del flujo de peticiones y respuestas HTTP (métodos GET/POST, cabeceras, formato JSON).

Al igual que en la primera parte, se incentivará la investigación de métodos de consulta asíncronos y la resolución de problemas de diseño de interfaz de forma independiente.

## 2. NIVEL A. INTEGRACIÓN DE LOS DATOS METEOROLÓGICOS CON UN FRONTEND ESTÁNDAR

### Descripción del nivel

En este nivel, el objetivo es crear un frontend sencillo para visualizar los datos meteorológicos recogidos por los sensores en la primera parte. Para ello, se deberá crear una API en Node-RED para obtener los datos y un frontend para visualizarlos. Es importante destacar que Node-RED se utilizará únicamente para servir la API y los archivos estáticos (HTML, CSS y JS), sin uso de frameworks. Todo el desarrollo del frontend deberá realizarse con tecnologías web estándar (HTML, CSS y JavaScript).

### Requisitos principales
- Creación de endpoints HTTP en Node-RED para obtener los datos meteorológicos. 
- Creación de un HTML donde se mostrarán los datos meteorológicos recogidos del flujo de Node-RED.
    - El formato para mostrar los datos sera de libre elección, pero se deberá mostrar de forma clara y concisa.
- Se considerará un plus el uso de estilos CSS para mejorar la presentación de los datos.

### Objetivo del nivel A
El propósito de esta práctica es que el alumno asimile el flujo básico de comunicación entre un cliente web y un servidor. Al finalizar, serás capaz de entender cómo se solicitan datos en segundo plano a una API, cómo se estructuran las respuestas en formato JSON y de qué manera la manipulación del DOM con JavaScript permite reflejar cambios en la interfaz de usuario sin necesidad de recargar la página web.

## 3. NIVEL B. INTEGRACIÓN Y VISUALIZACIÓN DE DATOS FINANCIEROS

### Descripción del nivel

En este nivel, el objetivo es crear una interfaz de usuario para crear un conversor de divisas a EUR. Para ello, se deberá crear una API en Node-RED para obtener los datos y un frontend para visualizarlos. Es importante destacar que Node-RED se utilizará únicamente para servir la API y los archivos estáticos (HTML, CSS y JS), sin uso de frameworks. Todo el desarrollo del frontend deberá realizarse con tecnologías web estándar (HTML, CSS y JavaScript).

### Requisitos principales
- Creación de endpoints HTTP en Node-RED para obtener los datos financieros.
- Creación de un HTML con una interfaz que permita convertir divisas a EUR. 
    - El conversor deberá permitir convertir divisas a EUR. Se seleccionara en un desplegable la divisa a convertir y se mostrará el resultado en EUR.
    - Se debera poder elegir la fecha de la cotización.
- Se considerará un plus el uso de estilos CSS para mejorar la presentación de los datos.

### Requisitos opcionales a valorar
- Que pueda convertir de divisas a EUR y de EUR a divisas (o a cualquier otra divisa).
- Que pueda seleccionar la divisa de origen y destino.

### Objetivo del nivel B

El propósito de este nivel es consolidar las competencias de desarrollo full-stack nativo mediante la resolución de problemas de cálculo dinámico y asincronía. El alumno aprenderá a diseñar una arquitectura desacoplada donde el frontend no solo consume datos, sino que interactúa activamente con el backend enviando parámetros específicos (como la divisa seleccionada o una fecha concreta en el histórico).