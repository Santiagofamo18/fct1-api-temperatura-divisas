# Integración de datos, APIs y automatización (Parte 1)

Este documento contiene la descripción y especificaciones de la primera parte del proyecto. El objetivo de las prácticas es comprender los flujos de integración de datos, el consumo de servicios de APIs externas y la automatización de tareas en segundo plano. Los alumnos resolverán los requisitos técnicos planteados de forma autónoma.

---

## 1. Objetivos de aprendizaje

El desarrollo de las prácticas aborda los siguientes conceptos tecnológicos:

*   Consulta y consumo de APIs HTTP externas.
*   Automatización de tareas en base a flujos de trabajo.
*   Despliegue y ejecución de servicios en contenedores Docker.
*   Persistencia de datos a través de motores de bases de datos relacionales.
*   Tratamiento y normalización de información heterogénea.

---

## 2. Nivel A: Ingesta periódica de datos meteorológicos

Consiste en desarrollar un proceso automatizado que consulte datos climatológicos de un servicio externo a intervalos regulares de tiempo.

*   **Infraestructura:** El entorno de ejecución se debe desplegar con Docker.
*   **Orquestación:** Se permite el uso de Node-RED para estructurar los flujos.
*   **Campos de almacenamiento mínimos:** Temperatura, fecha y hora del registro, localización.

---

## 3. Nivel B: Integración y consolidación de datos financieros

Consiste en realizar consultas a diferentes APIs de cotizaciones de cambio de divisas de forma simultánea. Se debe implementar la lógica necesaria para unificar los datos bajo el Euro como base común.

*   **Cálculo de medias:** El sistema debe calcular el valor medio diario de las cotizaciones obtenidas antes de guardarlas en PostgreSQL.
*   **Control de errores:** El proceso no debe detenerse si alguna API externa no devuelve datos válidos.
*   **Histórico de datos:** Los registros consolidados se deben escribir en una base de datos PostgreSQL de forma diaria.

---

## 4. Dinámica de seguimiento y evaluación

Se realizarán reuniones semanales de seguimiento técnico para evaluar el progreso y orientar las dudas detectadas. Al finalizar la práctica, el alumno realizará una exposición oral del proyecto y justificará sus decisiones de diseño.

### Registro de trabajo
Se mantendrá un archivo de registro diario donde se describan las tareas realizadas, los problemas detectados y las soluciones de programación implementadas. Este documento se entregará al tutor al finalizar el proyecto.
