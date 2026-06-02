# INTEGRACIÓN DE DATOS, APIS Y AUTOMATIZACIÓN

## 1. INTEGRACIÓN DE DATOS, APIS Y AUTOMATIZACIÓN

### Introducción general
Este proyecto de prácticas está diseñado para acercar al alumnado a problemas reales relacionados con la integración de datos, el consumo de APIs externas y la automatización de procesos.

En entornos actuales de desarrollo, gran parte de los sistemas no trabajan únicamente con datos internos, sino que dependen de información procedente de servicios externos. Estos datos deben ser consultados, procesados, almacenados y, en muchos casos, transformados para poder ser utilizados correctamente dentro de un sistema.

El objetivo de estas prácticas no es únicamente aprender herramientas concretas, sino entender cómo se diseña un flujo completo de datos desde su origen hasta su almacenamiento y posterior uso.

### Contexto y motivación del proyecto
En sistemas reales es habitual encontrarse con situaciones como:
* Necesidad de consultar datos externos de forma periódica (por ejemplo, datos meteorológicos u otros servicios en tiempo real).
* Integración de múltiples fuentes de información que pueden no ser completamente consistentes entre sí.
* Tratamiento de datos en diferentes formatos, estructuras o niveles de fiabilidad.
* Normalización y almacenamiento de información para su uso posterior en análisis o procesos internos.

El reto principal en estos sistemas no es únicamente obtener datos, sino garantizar que son coherentes, útiles y almacenados de forma estructurada.

### Objetivo formativo
A través de estas prácticas, el alumnado trabajará conceptos como:
* Consumo de APIs externas.
* Automatización de procesos mediante flujos.
* Uso de entornos contenerizados con Docker.
* Almacenamiento de datos en bases de datos.
* Tratamiento básico de información procedente de múltiples fuentes.
* Diseño de soluciones funcionales a partir de requisitos generales.

Se fomentará especialmente la capacidad de investigación autónoma y la toma de decisiones técnicas, ya que no se proporcionará una guía paso a paso, sino un conjunto de objetivos a cumplir.

## 2. NIVEL A – INTEGRACIÓN Y AUTOMATIZACIÓN DE DATOS METEOROLÓGICOS

### Descripción
En este nivel, el alumnado deberá desarrollar un sistema automatizado capaz de obtener datos meteorológicos de forma periódica desde una API pública.

El sistema deberá ejecutarse en un entorno Docker y utilizar una herramienta de automatización de flujos (como Node-RED o equivalente) para orquestar el proceso.

Cada cierto intervalo de tiempo, el sistema deberá:
* Consultar una API meteorológica.
* Obtener la temperatura de una localización concreta.
* Almacenar dicha información en una base de datos seleccionada por el alumno.

### Requisitos principales
* Uso de Docker como entorno de ejecución.
* Consumo de al menos una API externa de meteorología.
* Almacenamiento de datos en base de datos (libre elección).
* Registro mínimo de:
    * Temperatura
    * Fecha y hora
    * Localización
* Automatización del proceso de consulta periódica.

### Objetivo del nivel A
Introducir al alumnado en el ciclo completo de datos: obtención, procesamiento básico y almacenamiento.

## 3. NIVEL B – INTEGRACIÓN MULTI-API Y CONSOLIDACIÓN DE DATOS FINANCIEROS

### Descripción
Este nivel amplía el anterior incorporando mayor complejidad en el tratamiento de datos y en la integración de múltiples fuentes.

El sistema deberá trabajar con varias APIs de conversión de divisas, obteniendo información de tipos de cambio entre diferentes monedas.

El objetivo es construir un sistema capaz de consolidar información procedente de distintas fuentes, resolviendo posibles inconsistencias entre ellas.

El sistema deberá:
* Consultar múltiples APIs de conversión de moneda.
* Obtener datos de diferentes divisas (cuantas más mejor).
* Normalizar la información recibida.
* Guardar los datos de forma estructurada en una base de datos.
* Calcular un valor representativo o medio entre las distintas APIs para cada conversión.
* Gestionar casos en los que alguna API no devuelva información de una moneda concreta, sin interrumpir el flujo general.

### Requisitos principales
* Uso de Docker.
* Uso de al menos dos APIs distintas de conversión de divisas.
* Almacenamiento histórico de los datos.
* Procesamiento de datos procedentes de múltiples fuentes.
* Implementación de lógica de consolidación o media de valores.

### Requisitos opcionales
* Comparación entre APIs y detección de desviaciones.
* Ampliación del número de monedas soportadas.
* Visualización de datos históricos.
* Detección de valores anómalos.

### Objetivo del nivel B
Profundizar en la integración de múltiples fuentes de datos, introduciendo mayor complejidad en el tratamiento, validación y consolidación de la información.

## 4. NOTA PARA TUTORES
El objetivo de estas prácticas es que el alumnado desarrolle autonomía técnica y capacidad de resolución de problemas en un entorno cercano a un contexto profesional real.

No se proporciona una guía paso a paso, ya que se espera que el alumnado investigue, tome decisiones técnicas y construya la solución de forma autónoma. Se valorará especialmente la funcionalidad del sistema, la estructura de la solución, la capacidad de investigación, la gestión de errores y el tratamiento de datos.

### Seguimiento
Para el seguimiento del proyecto se propone la siguiente dinámica:
* Se podrá realizar una reunión inicial en la empresa, donde el alumnado conocerá el entorno de trabajo y se explicará el contexto de las prácticas, resolviendo dudas iniciales.
* Durante el desarrollo, se realizarán reuniones semanales de seguimiento con cada equipo para revisar el progreso y orientar el trabajo si es necesario.
* El equipo responsable estará disponible para resolver dudas técnicas o de enfoque durante todo el proceso.
* Al finalizar las prácticas, se realizará una reunión final de presentación, donde cada equipo expondrá el proyecto realizado y las decisiones tomadas.

### Registro del trabajo
El alumnado deberá mantener un log de trabajo durante todo el desarrollo de las prácticas, donde se reflejen tareas realizadas, problemas encontrados, decisiones técnicas y avances relevantes. Este registro se entregará al finalizar el proyecto.
