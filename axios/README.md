# Proyecto Axios

Proyecto de Procesadores de Lenguaje desarrollado en Nim,
que utiliza SQLite para almacenar el conocimiento y las reglas
necesarias para la traducción del español a Kethari y Ozh.

## Estado actual

El programa se conecta a SQLite, registra preguntas y normaliza
mayúsculas, espacios y signos mediante reglas versionadas.

Conserva las tildes en el texto analizado y genera una clave de
búsqueda sin acentos, manteniendo la ñ.

El módulo numérico reconoce y convierte cantidades escritas
en español entre 0 y 9999, utilizando el vocabulario y las
reglas almacenadas en la base de datos.

También identifica expresiones numéricas inválidas y conserva
la ambigüedad de palabras como "un" y "una".

Se cuenta con un analizador léxico construido manualmente
mediante un AFD, que permite reconocer tokens y conservar
sus posiciones dentro del texto normalizado.

El reconocimiento numérico se encuentra integrado con el
analizador léxico, permitiendo identificar cantidades dentro
de oraciones completas sin modificar los tokens originales.

Se implementó manualmente la distancia de Levenshtein
mediante programación dinámica.

El corrector ortográfico consulta el vocabulario de SQLite,
conserva las palabras reconocidas como válidas y mantiene
las alternativas cuando existen ambigüedades.

También se implementó la morfología verbal regular e
irregular, utilizando reglas almacenadas en SQLite para
identificar el infinitivo, la raíz base, la persona,
el número y el tiempo verbal.

Actualmente queda pendiente reconocer las perífrasis
verbales, integrar las formas verbales con el corrector
y conectar todos los módulos de análisis.

## Requisitos

- Nim.
- Nimble.
- SQLite.
- Paquete db_connector.

Para instalar el conector de SQLite:

```sh
nimble install db_connector
```

## Ejecución

Desde la carpeta axios, ejecutar:

```sh
nim c -r src/axios.nim BD/BaseAxios_verificada.db morfologia-2
```

El programa solicita una pregunta, conserva su texto original,
realiza la normalización y registra el resultado en SQLite.

Los módulos de análisis léxico, reconocimiento numérico,
Levenshtein, corrección ortográfica y morfología verbal
se desarrollan y prueban de manera independiente antes
de integrarse completamente en el programa principal.

## Base de datos SQLite

Los scripts de creación y los datos iniciales están en BD.

### Creación de la base de datos

Para crear la base, abre una terminal en axios/BD y ejecuta:

```sh
sqlite3 BaseAxios.db
```

Dentro de la consola SQLite:

```text
.read inicializar.sql
```

Este procedimiento requiere una base nueva. No debe repetirse
sobre una base ya cargada.

Los archivos deben conservarse en UTF-8. La carga del manual
utiliza readfile(), disponible en la consola SQLite.

Si se utiliza BaseAxios.db en lugar de BaseAxios_verificada.db,
se debe cambiar la ruta en los comandos de ejecución y pruebas.

### Verificación

Para verificar la base:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

La primera consulta debe devolver ok y la segunda no debe
devolver ninguna fila.

### Versiones del conocimiento

| Versión | Entradas léxicas | Dígitos | Reglas |
|---|---:|---:|---:|
| inicial-1 | 104 | 16 | 32 |
| normalizacion-1 | 104 | 16 | 42 |
| numeros-1 | 104 | 16 | 105 |
| morfologia-1 | 104 | 16 | 177 |
| morfologia-2 | 104 | 16 | 357 |

- inicial-1: contiene el vocabulario y las reglas iniciales
  de Kethari y Ozh.
- normalizacion-1: incorpora las reglas de normalización
  del español.
- numeros-1: incorpora el vocabulario numérico del español
  y los límites de las cantidades admitidas.
- morfologia-1: incorpora 72 reglas de conjugación verbal
  regular del español.
- morfologia-2: incorpora 12 reglas de clasificación verbal
  y 168 conjugaciones almacenadas explícitamente.

La base contiene 15 tablas e incluye almacenamiento para
fuentes, versiones, preguntas, correcciones, traducciones,
trazas y cargas.

Las nuevas reglas deben incorporarse mediante versiones
del conocimiento, conservando las versiones anteriores.

## Normalización y análisis de palabras

### Normalización

- Conversión de mayúsculas a minúsculas.
- Eliminación de espacios sobrantes.
- Tratamiento de signos de puntuación.
- Generación de claves de búsqueda sin tildes.
- Conservación de la letra ñ.
- Manejo de caracteres Unicode.
- Conservación del texto original.

### Reconocimiento numérico

- Reconocimiento del vocabulario numérico desde SQLite.
- Conversión de números escritos en letras hasta 9999.
- Validación de expresiones numéricas.
- Identificación de unidades numéricas ambiguas.
- Reconocimiento de cantidades dentro de oraciones completas.
- Reconocimiento de cantidades escritas con dígitos.
- Conservación de los tokens que forman cada cantidad.
- Registro de las posiciones iniciales y finales.
- Clasificación de cantidades válidas, ambiguas y no convertidas.
- Validación de los límites numéricos almacenados en SQLite.

### Ejemplos de conversión numérica

| Entrada | Resultado |
|---|---|
| cero | 0 |
| quince | 15 |
| dieciseis | 16 |
| treinta y dos | 32 |
| ciento cinco | 105 |
| doscientos quince | 215 |
| dos mil quince | 2015 |
| nueve mil novecientos noventa y nueve | 9999 |
| treinta y quince | Expresión inválida |
| cien cinco | Expresión inválida |
| un | Ambiguo |
| una | Ambiguo |

### Ejemplos de números dentro de oraciones

| Entrada | Resultado |
|---|---|
| Tenemos dos mil quince libros | 2015 |
| Llegan treinta y dos personas | 32 |
| Necesitamos cien litros | 100 |
| Tenemos veintidos libros | 22 |
| Llegan 15 personas | 15 |
| Tenemos cero errores | 0 |
| Tenemos una casa | Ambiguo |
| Tenemos 10000 libros | No convertido |

Los tokens originales no se reemplazan directamente por sus
valores numéricos. Las interpretaciones se conservan por
separado para mantener la información de la oración.

### Analizador léxico

El analizador léxico utiliza un autómata finito determinista
construido manualmente en Nim.

Reconoce los siguientes tipos de tokens:

| Tipo | Descripción |
|---|---|
| tkPalabra | Palabras formadas por letras |
| tkNumero | Cantidades escritas con dígitos |
| tkSigno | Signos de puntuación reconocidos |
| tkDesconocido | Caracteres o combinaciones no reconocidas |

Cada token contiene:

- Tipo.
- Lexema.
- Posición inicial.
- Posición final.

Las posiciones comienzan en cero y el extremo final es
exclusivo. Se calculan utilizando caracteres Unicode sobre
el texto normalizado.

Ejemplo:

```text
¿ cuándo llegan 15 ?
```

| Tipo | Lexema | Inicio | Fin |
|---|---|---:|---:|
| tkSigno | ¿ | 0 | 1 |
| tkPalabra | cuándo | 2 | 8 |
| tkPalabra | llegan | 9 | 15 |
| tkNumero | 15 | 16 | 18 |
| tkSigno | ? | 19 | 20 |

### Distancia de Levenshtein

Se implementó manualmente el algoritmo de Levenshtein
mediante programación dinámica.

El algoritmo calcula la cantidad mínima de operaciones
necesarias para transformar una palabra en otra.

Las operaciones permitidas son:

- Inserción.
- Eliminación.
- Sustitución.

Se utilizan caracteres Unicode para comparar correctamente
palabras con tildes y la letra ñ.

| Palabra original | Comparación | Distancia |
|---|---|---:|
| agua | agua | 0 |
| aguat | agua | 1 |
| llegn | llegan | 1 |
| caza | casa | 1 |
| agau | agua | 2 |
| camion | camión | 1 |
| ano | año | 1 |

Una distancia pequeña no significa necesariamente que una
palabra deba ser corregida.

### Corrector ortográfico

El corrector utiliza el vocabulario español almacenado
en SQLite y la distancia de Levenshtein.

El proceso de evaluación consiste en:

1. Buscar coincidencias exactas.
2. Buscar equivalencias mediante claves sin tildes.
3. Calcular la distancia de Levenshtein.
4. Conservar los candidatos con menor distancia.
5. Identificar sugerencias únicas y posibles ambigüedades.

Los límites de distancia establecidos inicialmente son:

| Longitud de la palabra | Distancia máxima |
|---|---:|
| 1 a 3 caracteres | 0 |
| 4 a 7 caracteres | 1 |
| 8 caracteres o más | 2 |

Los posibles estados son:

| Estado | Descripción |
|---|---|
| ecValida | Coincidencia exacta |
| ecEquivalente | Coincidencia mediante una clave sin tildes |
| ecSugerida | Existe un candidato cercano |
| ecAmbigua | Existen varios candidatos |
| ecDesconocida | No se encontraron candidatos |

El corrector no realiza sustituciones automáticas.

Las palabras reconocidas como válidas se conservan y,
cuando existe un empate, se mantienen las alternativas
para su posterior análisis.

La ausencia de una palabra en el vocabulario no implica
necesariamente que esté mal escrita.

Durante las pruebas con numeros-1 se cargaron 99 palabras
y se verificaron las coincidencias, sugerencias y empates.

Queda pendiente incorporar las formas verbales generadas
al vocabulario utilizado por el corrector.

### Morfología verbal

El analizador morfológico permite identificar las siguientes
características:

- Forma verbal.
- Infinitivo.
- Raíz base.
- Terminación, cuando se obtiene mediante una regla regular.
- Persona.
- Número.
- Tiempo verbal.
- Coincidencia exacta o mediante equivalencia sin tildes.

Se reconocen cuatro tiempos del modo indicativo:

- Presente.
- Pretérito perfecto simple.
- Pretérito imperfecto.
- Futuro simple.

También se reconocen los infinitivos.

### Morfología verbal regular

Las terminaciones verbales se almacenan en SQLite mediante
72 reglas correspondientes a los grupos ar, er e ir.

Actualmente se generan las conjugaciones de los siguientes
verbos regulares del vocabulario:

| Infinitivo | Raíz base |
|---|---|
| escuchar | escuch |
| esperar | esper |
| hablar | habl |
| llegar | lleg |
| visitar | visit |

También se contempla el ajuste ortográfico de llegar
a llegué.

### Morfología verbal irregular

Las formas que requieren un tratamiento especial se
almacenan explícitamente en SQLite.

| Infinitivo | Presente | Pretérito | Futuro |
|---|---|---|---|
| enviar | envío | envié | enviaré |
| estar | estoy | estuve | estaré |
| querer | quiero | quise | querré |
| ser | soy | fui | seré |
| venir | vengo | vine | vendré |
| ver | veo | vi | veré |
| ir | voy | fui | iré |

El verbo enviar se almacena explícitamente por sus
particularidades de acentuación.

El verbo ir se incorpora como conocimiento morfológico
del español para reconocer construcciones verbales.

Las formas explícitas conservan la raíz base registrada
para el infinitivo, sin inventar una separación entre
raíz superficial y terminación cuando no corresponde.

La clasificación de los verbos y sus conjugaciones
se consulta desde SQLite.

Con morfologia-2 se generan 300 registros morfológicos,
correspondientes a 12 infinitivos y sus conjugaciones.

### Ejemplos de análisis morfológico

| Entrada | Infinitivo | Persona | Número | Tiempo |
|---|---|---|---|---|
| llegas | llegar | 2 | Singular | Presente |
| llegaron | llegar | 3 | Plural | Pretérito |
| llegaban | llegar | 3 | Plural | Imperfecto |
| llegarán | llegar | 3 | Plural | Futuro |
| quiero | querer | 1 | Singular | Presente |
| estuvieron | estar | 3 | Plural | Pretérito |
| vendrán | venir | 3 | Plural | Futuro |
| somos | ser | 1 | Plural | Presente |
| van | ir | 3 | Plural | Presente |

### Ambigüedades morfológicas

Una forma verbal puede tener varias interpretaciones.

| Entrada | Posibles interpretaciones |
|---|---|
| hablamos | Presente o pretérito de hablar |
| fui | Pretérito de ser o ir |
| envio | Presente o pretérito de enviar |
| llego | Presente de llegar o pretérito sin tilde |

El analizador conserva las interpretaciones posibles
sin seleccionar automáticamente una de ellas.

La resolución definitiva depende del contexto y de
las siguientes fases del procesamiento.

El alcance morfológico corresponde al vocabulario
actual del proyecto y a los tiempos verbales definidos.

## Módulos desarrollados

| Archivo | Responsabilidad |
|---|---|
| axios.nim | Programa principal |
| base_datos.nim | Conexión y consultas a SQLite |
| normalizador.nim | Normalización y claves de búsqueda |
| numeros.nim | Reconocimiento y composición numérica |
| lexico.nim | AFD léxico y generación de tokens |
| numeros_en_texto.nim | Reconocimiento de cantidades en oraciones |
| levenshtein.nim | Cálculo de la distancia entre palabras |
| corrector.nim | Evaluación y sugerencias ortográficas |
| morfologia.nim | Análisis morfológico regular e irregular |

## Pruebas

Las pruebas deben ejecutarse desde la carpeta axios.

### Conexión con SQLite

```sh
nim c -r src/prueba_bd.nim BD/BaseAxios_verificada.db
```

### Registro de preguntas

```sh
nim c -r src/prueba_registro.nim BD/BaseAxios_verificada.db
```

### Reconocimiento del vocabulario numérico

```sh
nim c -r src/prueba_numeros.nim BD/BaseAxios_verificada.db
```

### Composición de números

```sh
nim c -r src/prueba_composicion.nim BD/BaseAxios_verificada.db
```

### Analizador léxico

```sh
nim c -r src/prueba_lexico.nim
```

### Reconocimiento de números en oraciones

```sh
nim c -r src/prueba_numeros_texto.nim BD/BaseAxios_verificada.db
```

### Distancia de Levenshtein

```sh
nim c -r src/prueba_levenshtein.nim
```

### Corrector ortográfico

```sh
nim c -r src/prueba_corrector.nim BD/BaseAxios_verificada.db
```

### Morfología verbal regular

```sh
nim c -r src/prueba_morfologia.nim BD/BaseAxios_verificada.db
```

### Morfología verbal irregular

```sh
nim c -r src/prueba_morfologia_irregular.nim BD/BaseAxios_verificada.db
```

## Estado de las funcionalidades

### Normalización y análisis de palabras — Natalia

- [x] Conectar Nim con SQLite.
- [x] Registrar preguntas y trazas de normalización.
- [x] Normalizar mayúsculas, espacios y signos.
- [x] Aceptar entradas sin tildes mediante claves de búsqueda.
- [x] Incorporar el vocabulario numérico en SQLite.
- [x] Convertir números escritos en letras hasta 9999.
- [x] Implementar el AFD léxico manual.
- [x] Generar tokens con sus posiciones.
- [x] Reconocer números dentro de oraciones completas.
- [x] Implementar la distancia de Levenshtein.
- [x] Implementar el corrector ortográfico.
- [x] Gestionar empates y sugerencias de corrección.
- [x] Implementar la morfología verbal regular.
- [x] Implementar la morfología verbal irregular.
- [x] Identificar raíz base, persona, número y tiempo verbal.
- [x] Incorporar reglas morfológicas regulares en SQLite.
- [x] Incorporar conjugaciones explícitas en SQLite.
- [x] Conservar interpretaciones morfológicas ambiguas.
- [ ] Reconocer construcciones verbales como "van a llegar".
- [ ] Incorporar las formas verbales válidas al corrector.
- [ ] Registrar las correcciones aceptadas.
- [ ] Integrar las fases de normalización y análisis.
- [ ] Completar las pruebas de integración de estos módulos.
- [ ] Entregar tokens, correcciones e interpretaciones
      morfológicas a Santiago.

## Alcance de la entrega de Natalia

La fase de normalización y análisis de palabras debe
entregar al analizador sintáctico:

- Texto normalizado.
- Tokens con sus posiciones.
- Cantidades numéricas reconocidas.
- Sugerencias y correcciones realizadas.
- Posibles interpretaciones morfológicas.
- Ambigüedades detectadas.

El análisis sintáctico, la representación intermedia
y la generación y validación de traducciones corresponden
a otras fases del proyecto desarrolladas por el equipo.

## Documentación

La bitácora de decisiones se encuentra en:

docs/BITACORA.MD

En ella se registran los problemas encontrados, las alternativas,
las decisiones tomadas, sus justificaciones y los resultados
de las pruebas realizadas durante el desarrollo.

Las decisiones registradas actualmente son:

| Código | Decisión |
|---|---|
| D001 | Numeración de Kethari |
| D002 | Tildes y versiones del conocimiento |
| D003 | Vocabulario numérico del español |
| D004 | Composición de números en español |
| D005 | Diseño del AFD léxico y posiciones |
| D006 | Integración de números en oraciones |
| D007 | Distancia de Levenshtein |
| D008 | Corrección ortográfica y manejo de ambigüedades |
| D009 | Morfología verbal regular |
| D010 | Morfología verbal irregular |

## Tecnologías utilizadas

- Nim.
- SQLite.
- Git.
- Markdown.