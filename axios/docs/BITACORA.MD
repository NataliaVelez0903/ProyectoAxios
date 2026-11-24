# Bitácora de decisiones

## D001 — Numeración de Kethari

**Fecha:** 2026-11-22
**Responsables:** Natalia Velez Orjuela

### Problema
El manual solo proporciona dígitos de cero a cinco,
pero necesitamos representar cantidades mayores.

### Alternativas
1. Interpretar que es decimal y faltan cuatro dígitos.
2. Interpretar que utiliza base seis.

### Decisión
Usar base seis para Kethari.

### Justificación
La señal “ra-sel” representa quince:
2 × 6 + 3 = 15.

La señal “ti-vo” representa seis:
1 × 6 + 0 = 6.

### Prueba
Comprobar que el conversor genera:
- 6 → ti-vo
- 15 → ra-sel

Comprobar también la conversión inversa.

### Estado y resultado
Pendiente: el conversor todavía no está implementado.

## D002 — Tildes y versiones del conocimiento

**Fecha:** 2026-11-24
**Responsables:**Natalia Velez Orjuela 

### Problema
Aceptar entradas sin tildes sin perder información del texto
original ni cambiar la interpretación de preguntas anteriores.

### Alternativas
1. Eliminar las tildes del texto utilizado para el análisis.
2. Conservarlas y generar una clave adicional para las búsquedas.

### Decisión
Conservar las tildes y la ñ en el texto analizado.
Configurar equivalencias sin acentos para las búsquedas y
separar los signos sin eliminarlos.

Guardar estas reglas en normalizacion-1, conservando inicial-1.

### Justificación
Eliminar las tildes puede confundir formas como envío y envió.
Las versiones permiten conservar el conocimiento usado anteriormente.

### Prueba y resultado
La consulta de reglas devuelve 32 para inicial-1 y 42 para
normalizacion-1. La comprobación de claves foráneas no devuelve errores.

Se verificó en Nim la separación de signos y la conservación de
tildes. La pregunta 8, procesada con normalizacion-1, almacenó
“¿ cuándo vendrán ustedes ?” y conservó el texto original.