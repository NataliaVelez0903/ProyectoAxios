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
nim c -r src/axios.nim BD/BaseAxios_verificada.db numeros-1
```

El programa solicita una pregunta, conserva su texto original,
realiza la normalización y registra el resultado en SQLite.

La conversión numérica está implementada en un módulo
independiente, pendiente de integrarse al procesamiento
de oraciones completas.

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

### Verificación

Para verificar la base:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

La primera consulta debe devolver ok; la segunda,
ninguna fila.

### Versiones del conocimiento

| Versión | Entradas léxicas | Dígitos | Reglas |
|---|---:|---:|---:|
| inicial-1 | 104 | 16 | 32 |
| normalizacion-1 | 104 | 16 | 42 |
| numeros-1 | 104 | 16 | 105 |

- inicial-1: contiene el vocabulario y las reglas iniciales
  de Kethari y Ozh.
- normalizacion-1: incorpora las reglas de normalización
  del español.
- numeros-1: incorpora el vocabulario numérico del español
  y los límites de las cantidades admitidas.

La base contiene 15 tablas e incluye almacenamiento para
fuentes, versiones, preguntas, correcciones, traducciones,
trazas y cargas.

Las nuevas reglas deben incorporarse mediante versiones
del conocimiento, conservando las versiones anteriores.

## Normalización y análisis de palabras

Actualmente se encuentran implementadas las siguientes
funcionalidades:

- Conversión de mayúsculas a minúsculas.
- Eliminación de espacios sobrantes.
- Tratamiento de signos de puntuación.
- Generación de claves de búsqueda sin tildes.
- Conservación de la letra ñ.
- Reconocimiento del vocabulario numérico.
- Conversión de números escritos en letras hasta 9999.
- Validación de expresiones numéricas.
- Identificación de unidades numéricas ambiguas.
- Analizador léxico mediante un AFD construido manualmente.
- Reconocimiento de palabras, números y signos de puntuación.
- Identificación de caracteres y tokens desconocidos.
- Registro de posiciones de inicio y fin de cada token.
- Manejo de caracteres Unicode.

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

## Funcionalidades pendientes

- [x] Implementar el AFD léxico manual.
- [x] Generar tokens con sus posiciones.
- [ ] Integrar los números dentro de oraciones completas.
- [ ] Implementar la distancia de Levenshtein.
- [ ] Gestionar correcciones y posibles ambigüedades.
- [ ] Implementar la morfología verbal regular e irregular.
- [ ] Reconocer construcciones verbales como "van a llegar".
- [ ] Incorporar las reglas morfológicas en SQLite.
- [ ] Implementar el análisis sintáctico.
- [ ] Construir la representación intermedia.
- [ ] Generar traducciones en Kethari y Ozh.
- [ ] Validar las traducciones generadas.
- [ ] Implementar los comandos de consola.
- [ ] Implementar la actualización del conocimiento.
- [ ] Completar las pruebas de integración.

## Documentación

La bitácora de decisiones se encuentra en:

docs/BITACORA.MD

En ella se registran los problemas encontrados, las alternativas,
las decisiones tomadas, sus justificaciones y los resultados
de las pruebas realizadas durante el desarrollo.

## Tecnologías utilizadas

- Nim.
- SQLite.
- Git.
- Markdown.