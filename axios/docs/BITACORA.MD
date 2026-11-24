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
Pendiente: el conversor de numeración de Kethari
todavía no está implementado.


## D002 — Tildes y versiones del conocimiento

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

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
normalizacion-1. La comprobación de claves foráneas no devuelve
errores.

Se verificó en Nim la separación de signos y la conservación de
tildes. La pregunta 8, procesada con normalizacion-1, almacenó
“¿ cuándo vendrán ustedes ?” y conservó el texto original.


## D003 — Vocabulario numérico del español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El sistema necesita reconocer números escritos en español,
incluyendo palabras con tildes, variantes de género y palabras
que pueden tener más de una interpretación.

### Alternativas
1. Escribir directamente el vocabulario numérico en el código Nim.
2. Almacenar el vocabulario como reglas en SQLite y consultarlo
   desde Nim.

### Decisión
Almacenar el vocabulario numérico en SQLite mediante una nueva
versión del conocimiento llamada numeros-1.

Clasificar las palabras numéricas en los siguientes grupos:
- Cero.
- Unidades.
- Unidades ambiguas.
- Números simples.
- Decenas.
- Centenas.
- Centenas exactas.
- Millares.
- Conectores.

También se establecen los límites mínimo y máximo de las
cantidades admitidas, correspondientes a 0 y 9999.

### Justificación
Guardar el vocabulario en la base de datos permite modificar
o ampliar el conocimiento sin tener que cambiar directamente
el código fuente.

La clasificación facilita la construcción de números compuestos.

Se decidió utilizar Option en Nim para diferenciar una palabra
desconocida, un número con valor cero y un conector sin valor
numérico.

Las palabras “un” y “una” se clasifican como ambiguas porque
pueden funcionar como artículos o como números.

### Prueba y resultado
Se verificó la carga de numeros-1, obteniendo 105 reglas,
104 entradas léxicas y 16 dígitos.

La comprobación de integridad y claves foráneas no presentó
errores.

Mediante prueba_numeros.nim se comprobó el reconocimiento de:
- quince
- dieciseis
- VEINTIDÓS
- cero
- un
- una
- ciento
- quinientas
- mil

También se comprobó el reconocimiento del conector “y” y el
tratamiento de “agua” como palabra no numérica.

### Estado
Implementado.


## D004 — Composición de números en español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Reconocer palabras numéricas de manera individual no es
suficiente para interpretar cantidades compuestas como
“treinta y dos” o “dos mil quince”.

También es necesario evitar que el programa acepte expresiones
numéricas incorrectas.

### Alternativas
1. Sumar directamente los valores de las palabras reconocidas.
2. Aplicar reglas de composición según el grupo numérico
   al que pertenece cada palabra.

### Decisión
Implementar funciones en numeros.nim para convertir unidades,
decenas, centenas y millares.

Utilizar el vocabulario almacenado en SQLite y comprobar que
el resultado se encuentre entre 0 y 9999.

Mantener la ambigüedad de “un” y “una” cuando aparecen de
manera aislada.

Rechazar las expresiones que no cumplan con las reglas
de composición implementadas.

### Justificación
Sumar directamente los valores permitiría aceptar expresiones
incorrectas como “treinta y quince”.

Separar el procesamiento de decenas, centenas y millares
facilita la validación de las cantidades y permite organizar
el código en funciones más pequeñas.

Además, consultar los límites desde SQLite evita establecerlos
directamente en el código del conversor.

### Prueba
Se creó prueba_composicion.nim para comprobar expresiones
válidas, inválidas y ambiguas.

Algunos casos válidos son:
- cero → 0
- quince → 15
- dieciseis → 16
- treinta y dos → 32
- ciento cinco → 105
- doscientos quince → 215
- mil → 1000
- dos mil quince → 2015
- dos mil trescientos cuarenta y cinco → 2345
- nueve mil novecientos noventa y nueve → 9999

Algunos casos inválidos son:
- treinta y quince
- treinta dos
- cien cinco
- ciento
- dos mil mil
- uno mil
- diez mil
- mil cero

También se comprueba que “un” y “una” no se conviertan
automáticamente cuando aparecen de manera aislada.

### Estado y resultado
La composición numérica se encuentra implementada en
numeros.nim y cuenta con pruebas automáticas.

Queda pendiente integrar el reconocimiento de cantidades
dentro de oraciones completas, conservando las posiciones
de las palabras y sus posibles ambigüedades.


## D005 — Diseño del AFD léxico y posiciones

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El sistema necesita separar las oraciones en unidades léxicas
para que puedan ser procesadas por las siguientes fases.

También es necesario conservar las posiciones de los tokens
para registrar correcciones y posibles errores.

### Alternativas
1. Utilizar expresiones regulares.
2. Utilizar un generador automático de analizadores léxicos.
3. Construir manualmente un autómata finito determinista.

### Decisión
Implementar un AFD manual en Nim, dentro del archivo lexico.nim.

El analizador reconoce cuatro tipos de tokens:
- Palabras.
- Números.
- Signos.
- Elementos desconocidos.

Cada token almacena su tipo, lexema, posición inicial y
posición final.

Las posiciones comienzan en cero y el extremo final es
exclusivo. Se trabaja con caracteres Unicode sobre el texto
normalizado.

### Justificación
Construir el AFD manualmente permite controlar las transiciones
entre estados y cumplir con los requisitos del proyecto.

El uso de Unicode permite manejar correctamente las tildes,
la ñ y los signos de interrogación del español.

Conservar las posiciones facilita el registro posterior de
correcciones y errores sin perder la ubicación de los tokens.

### Prueba y resultado
Se ejecutó prueba_lexico.nim para verificar:

- Reconocimiento de palabras con tildes.
- Reconocimiento de números escritos con dígitos.
- Separación de signos de puntuación.
- Posiciones iniciales y finales.
- Identificación de caracteres desconocidos.
- Identificación de combinaciones de letras y números.
- Procesamiento de entradas vacías.

Resultado: Pruebas del AFD lexico: OK.

### Estado
Implementado y probado.

Queda pendiente integrar el AFD con el reconocimiento de
números compuestos y las siguientes fases del procesamiento.