# Proyecto Axios

Proyecto de Procesadores de Lenguaje desarrollado en Nim,
que utiliza SQLite para almacenar el conocimiento y las reglas
necesarias para la traducción del español a Kethari y Ozh.

## Estado actual

Se encuentran implementados los módulos correspondientes
a la normalización y análisis de palabras, desarrollados
por Natalia Velez Orjuela.

El sistema permite:

- Normalizar textos escritos en español.
- Reconocer palabras con y sin tildes.
- Conservar la letra ñ y los signos de puntuación.
- Generar tokens mediante un AFD construido manualmente.
- Reconocer números escritos en letras y dígitos.
- Convertir cantidades enteras entre 0 y 9999.
- Identificar posibles errores ortográficos.
- Generar sugerencias mediante la distancia de Levenshtein.
- Conservar las palabras válidas.
- Identificar ambigüedades ortográficas y morfológicas.
- Reconocer conjugaciones verbales regulares e irregulares.
- Reconocer perífrasis verbales.
- Aplicar y registrar las correcciones aceptadas en SQLite.

Los módulos se encuentran integrados mediante
analisis_palabras.nim.

La información generada se conserva en estructuras que
pueden ser utilizadas por las siguientes fases del proyecto.

Queda pendiente confirmar las pruebas finales de regresión
y realizar la entrega formal al analizador sintáctico.

## Requisitos

- Nim.
- Nimble.
- SQLite.
- Paquete db_connector.

Para instalar el conector de SQLite:

```sh
nimble install db_connector
```

El desarrollo y las pruebas se realizaron utilizando
Nim 2.2.12 y SQLite en Windows.

## Ejecución

Desde la carpeta axios, ejecutar:

```sh
nim c -r src/axios.nim BD/BaseAxios_verificada.db morfologia-3
```

El programa principal solicita una pregunta, conserva
su texto original, realiza la normalización y registra
el resultado en SQLite.

Los módulos de análisis de palabras y registro de
correcciones pueden utilizarse de manera independiente.

Su funcionamiento conjunto se verifica mediante
prueba_integracion.nim y prueba_correcciones.nim.

La conexión con las siguientes fases del procesamiento
se realiza mediante las estructuras de resultados
generadas por estos módulos.

## Base de datos SQLite

Los scripts de creación y los datos iniciales están
ubicados en la carpeta BD.

### Creación de la base de datos

Para crear la base, abrir una terminal en axios/BD
y ejecutar:

```sh
sqlite3 BaseAxios.db
```

Dentro de la consola SQLite:

```text
.bail on
.read inicializar.sql
```

Este procedimiento requiere una base nueva.

No debe repetirse sobre una base que ya contiene
las versiones del conocimiento.

Los archivos deben conservarse en UTF-8.

La carga del manual utiliza readfile(), disponible
en la consola SQLite.

Si se utiliza BaseAxios.db en lugar de
BaseAxios_verificada.db, se debe cambiar la ruta
en los comandos de ejecución y pruebas.

### Verificación de la base de datos

Ejecutar las siguientes consultas:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

La primera consulta debe devolver ok y la segunda
no debe devolver ninguna fila.

### Versiones del conocimiento

| Versión | Entradas léxicas | Dígitos | Reglas |
|---|---:|---:|---:|
| inicial-1 | 104 | 16 | 32 |
| normalizacion-1 | 104 | 16 | 42 |
| numeros-1 | 104 | 16 | 105 |
| morfologia-1 | 104 | 16 | 177 |
| morfologia-2 | 104 | 16 | 357 |
| morfologia-3 | 104 | 16 | 361 |

Los conteos corresponden a las versiones desarrolladas
y a los resultados esperados de sus scripts de carga.

- inicial-1: contiene el vocabulario y las reglas
  iniciales de Kethari y Ozh.

- normalizacion-1: incorpora las reglas de
  normalización del español.

- numeros-1: incorpora el vocabulario numérico
  y los límites de las cantidades admitidas.

- morfologia-1: incorpora 72 reglas de conjugación
  verbal regular.

- morfologia-2: incorpora 12 reglas de clasificación
  verbal y 168 conjugaciones explícitas.

- morfologia-3: incorpora cuatro reglas para reconocer
  la construcción ir + a + infinitivo.

La base contiene 15 tablas e incluye almacenamiento
para fuentes, versiones, preguntas, correcciones,
traducciones, trazas y cargas.

Las nuevas reglas deben incorporarse mediante versiones
del conocimiento, conservando las versiones anteriores.

### Scripts de conocimiento

| Archivo | Responsabilidad |
|---|---|
| inicializar.sql | Inicialización de una base nueva |
| numeros_v1.sql | Vocabulario y límites numéricos |
| morfologia_v1.sql | Reglas de conjugación regular |
| morfologia_v2.sql | Clasificación y conjugaciones explícitas |
| morfologia_v3.sql | Reglas de perífrasis verbales |

El archivo inicializar.sql debe incluir la ejecución
de los scripts de conocimiento en el orden correspondiente.

Las bases de datos locales y los ejecutables generados
por las compilaciones no deben incluirse en los commits.

## Normalización y análisis de palabras

### Normalización

Actualmente se encuentran implementadas las siguientes
funcionalidades:

- Conversión de mayúsculas a minúsculas.
- Eliminación de espacios sobrantes.
- Separación de signos de puntuación.
- Generación de claves de búsqueda sin tildes.
- Conservación de la letra ñ.
- Manejo de caracteres Unicode.
- Conservación del texto original.

Las reglas de normalización se consultan desde SQLite
según la versión del conocimiento seleccionada.

### Ejemplo de normalización

Entrada:

```text
¿ CUÁNDO   VENDRÁN USTEDES?
```

Texto normalizado:

```text
¿ cuándo vendrán ustedes ?
```

Las tildes se conservan en el texto normalizado.

Para realizar búsquedas se genera una clave adicional
que permite reconocer palabras ingresadas sin tildes.

Por ejemplo:

| Palabra | Clave de búsqueda |
|---|---|
| cuándo | cuando |
| vendrán | vendran |
| envío | envio |
| envió | envio |
| año | año |

La letra ñ no se reemplaza por la letra n.

## Reconocimiento numérico

El módulo numérico reconoce cantidades entre 0 y 9999
utilizando el vocabulario y los límites almacenados
en SQLite.

Las palabras numéricas se clasifican en:

- Cero.
- Unidades.
- Unidades ambiguas.
- Números simples.
- Decenas.
- Centenas.
- Centenas exactas.
- Millares.
- Conectores.

El módulo permite:

- Reconocer números escritos en letras.
- Reconocer cantidades escritas con dígitos.
- Componer unidades, decenas, centenas y millares.
- Validar expresiones numéricas.
- Identificar expresiones ambiguas.
- Reconocer cantidades dentro de oraciones completas.
- Conservar los tokens y sus posiciones.
- Consultar los límites numéricos desde SQLite.

Las palabras "un" y "una" se consideran ambiguas
porque pueden funcionar como artículos o números.

### Ejemplos de conversión numérica

| Entrada | Resultado |
|---|---|
| cero | 0 |
| quince | 15 |
| dieciseis | 16 |
| veintidós | 22 |
| treinta y dos | 32 |
| ciento cinco | 105 |
| doscientos quince | 215 |
| mil | 1000 |
| dos mil quince | 2015 |
| dos mil trescientos cuarenta y cinco | 2345 |
| nueve mil novecientos noventa y nueve | 9999 |
| treinta y quince | Expresión inválida |
| cien cinco | Expresión inválida |
| ciento | Expresión inválida |
| diez mil | Fuera del rango admitido |
| un | Ambiguo |
| una | Ambiguo |

### Números dentro de oraciones

El módulo numeros_en_texto.nim permite identificar
cantidades numéricas dentro de los tokens generados
por el analizador léxico.

| Entrada | Resultado |
|---|---|
| Tenemos dos mil quince libros | 2015 |
| Llegan treinta y dos personas | 32 |
| Necesitamos cien litros | 100 |
| Tenemos veintidos libros | 22 |
| Llegan 15 personas | 15 |
| Tenemos cero errores | 0 |
| Tenemos una casa | Ambiguo |
| Tenemos treinta y quince libros | No convertido |
| Tenemos 10000 libros | No convertido |

Los resultados numéricos pueden presentar los
siguientes estados:

| Estado | Descripción |
|---|---|
| enValido | Cantidad reconocida y válida |
| enAmbiguo | Cantidad con una posible interpretación ambigua |
| enNoConvertido | Expresión que no pudo convertirse |

Cada interpretación numérica conserva:

- Texto de la cantidad.
- Valor numérico, cuando corresponde.
- Estado.
- Posición inicial.
- Posición final.
- Índice del primer token.
- Índice final exclusivo de los tokens.

Los tokens originales no se reemplazan directamente
por sus valores numéricos.

Las interpretaciones se conservan por separado para
mantener la información de la oración.

## Analizador léxico

El analizador léxico utiliza un autómata finito
determinista construido manualmente en Nim.

No se utilizan generadores automáticos de analizadores
léxicos.

El módulo se encuentra en lexico.nim.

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

Las posiciones comienzan en cero y el extremo final
es exclusivo.

Se calculan utilizando caracteres Unicode sobre
el texto normalizado.

### Ejemplo de análisis léxico

Texto normalizado:

```text
¿ cuándo llegan 15 ?
```

Resultado:

| Tipo | Lexema | Inicio | Fin |
|---|---|---:|---:|
| tkSigno | ¿ | 0 | 1 |
| tkPalabra | cuándo | 2 | 8 |
| tkPalabra | llegan | 9 | 15 |
| tkNumero | 15 | 16 | 18 |
| tkSigno | ? | 19 | 20 |

El analizador también permite identificar elementos
desconocidos y combinaciones de letras y números.

## Distancia de Levenshtein

Se implementó manualmente el algoritmo de Levenshtein
mediante programación dinámica.

El módulo se encuentra en levenshtein.nim.

La función distanciaLevenshtein calcula la cantidad
mínima de operaciones necesarias para transformar
una palabra en otra.

Las operaciones permitidas son:

- Inserción.
- Eliminación.
- Sustitución.

Cada operación tiene un costo de uno.

Los caracteres iguales tienen un costo de cero.

Se utilizan caracteres Unicode para comparar
correctamente las palabras con tildes y la letra ñ.

### Ejemplos

| Palabra original | Comparación | Distancia |
|---|---|---:|
| agua | agua | 0 |
| aguat | agua | 1 |
| llegn | llegan | 1 |
| caza | casa | 1 |
| agau | agua | 2 |
| paz | agua | 4 |
| camion | camión | 1 |
| ano | año | 1 |

Una distancia pequeña no significa necesariamente
que una palabra deba ser corregida.

## Corrector ortográfico

El corrector utiliza el vocabulario español almacenado
en SQLite, las palabras numéricas y las formas
verbales reconocidas.

El módulo se encuentra en corrector.nim.

El proceso de evaluación consiste en:

1. Buscar coincidencias exactas.
2. Buscar equivalencias mediante claves sin tildes.
3. Calcular la distancia de Levenshtein.
4. Conservar los candidatos con menor distancia.
5. Identificar sugerencias únicas y posibles ambigüedades.

Los límites de distancia establecidos son:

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

Las palabras reconocidas como válidas se conservan.

Cuando existe un empate, se mantienen las alternativas
para su posterior análisis.

La ausencia de una palabra en el vocabulario no implica
necesariamente que esté mal escrita.

Las correcciones no se aplican automáticamente.

### Ejemplos de corrección

| Entrada | Resultado posible |
|---|---|
| agua | Palabra válida |
| aguat | Sugerencia: agua |
| llegn | Entre los candidatos: llegan |
| cuando | Equivalencia con cuándo |
| envio | Ambigüedad entre envío y envió |
| llegaron | Conjugación válida |
| xyz | Palabra desconocida |

Los candidatos pueden variar dependiendo del
vocabulario y de la versión del conocimiento.

Durante las pruebas iniciales con numeros-1 se
cargaron 99 palabras.

Posteriormente, el vocabulario se amplió mediante
la incorporación de las conjugaciones verbales.

## Morfología verbal

El analizador morfológico se encuentra en morfologia.nim.

Permite identificar:

- Forma verbal.
- Infinitivo.
- Raíz base.
- Terminación, cuando corresponde.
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

Las terminaciones verbales se almacenan en SQLite
mediante 72 reglas correspondientes a los grupos
ar, er e ir.

Actualmente se generan conjugaciones de los
siguientes verbos:

| Infinitivo | Raíz base |
|---|---|
| escuchar | escuch |
| esperar | esper |
| hablar | habl |
| llegar | lleg |
| visitar | visit |

También se contempla el ajuste ortográfico de
los verbos terminados en gar.

Por ejemplo:

```text
llegar → llegué
```

Las reglas de conjugación se consultan desde
la versión del conocimiento seleccionada.

### Morfología verbal irregular

Las formas que requieren un tratamiento especial
se almacenan explícitamente en SQLite.

| Infinitivo | Presente | Pretérito | Futuro |
|---|---|---|---|
| enviar | envío | envié | enviaré |
| estar | estoy | estuve | estaré |
| querer | quiero | quise | querré |
| ser | soy | fui | seré |
| venir | vengo | vine | vendré |
| ver | veo | vi | veré |
| ir | voy | fui | iré |

El verbo enviar se almacena explícitamente por
sus particularidades de acentuación.

El verbo ir se incorpora como conocimiento
morfológico del español.

Las formas explícitas conservan la raíz base
asociada al infinitivo.

No se establece una terminación cuando la forma
no se obtiene mediante una regla regular.

La clasificación de los verbos se almacena en SQLite.

Se generan 300 registros morfológicos correspondientes
a 12 infinitivos y sus conjugaciones.

### Ejemplos de análisis morfológico

| Entrada | Infinitivo | Raíz base | Persona | Número | Tiempo |
|---|---|---|---:|---|---|
| llegas | llegar | lleg | 2 | Singular | Presente |
| llegaron | llegar | lleg | 3 | Plural | Pretérito |
| llegaban | llegar | lleg | 3 | Plural | Imperfecto |
| llegarán | llegar | lleg | 3 | Plural | Futuro |
| quiero | querer | quer | 1 | Singular | Presente |
| estuvieron | estar | est | 3 | Plural | Pretérito |
| vendrán | venir | ven | 3 | Plural | Futuro |
| somos | ser | s | 1 | Plural | Presente |
| van | ir | ir | 3 | Plural | Presente |

### Ambigüedades morfológicas

Una forma verbal puede tener varias interpretaciones.

| Entrada | Posibles interpretaciones |
|---|---|
| hablamos | Presente o pretérito de hablar |
| fui | Pretérito de ser o ir |
| envio | Presente o pretérito de enviar |
| llego | Presente o pretérito sin tilde de llegar |

El analizador conserva todas las interpretaciones
encontradas dentro de las formas verbales admitidas.

La resolución definitiva depende del contexto
y de las siguientes fases del procesamiento.

## Perífrasis verbales

El módulo perifrasis.nim permite reconocer
construcciones formadas por varias palabras.

Actualmente se reconoce la construcción:

```text
ir + a + infinitivo
```

El módulo identifica:

- Verbo auxiliar.
- Verbo principal.
- Raíz base del verbo principal.
- Persona.
- Número.
- Posible interpretación temporal.
- Posiciones de la construcción.
- Tokens que forman la expresión.
- Necesidad de análisis contextual.

### Ejemplos de perífrasis verbales

| Entrada | Verbo principal | Persona | Número | Tiempo posible |
|---|---|---:|---|---|
| voy a llegar | llegar | 1 | Singular | Futuro perifrástico |
| vas a hablar | hablar | 2 | Singular | Futuro perifrástico |
| va a enviar | enviar | 3 | Singular | Futuro perifrástico |
| vamos a escuchar | escuchar | 1 | Plural | Futuro perifrástico |
| van a venir | venir | 3 | Plural | Futuro perifrástico |
| van a llegar | llegar | 3 | Plural | Futuro perifrástico |
| iban a llegar | llegar | 3 | Plural | Prospectivo pasado |

### Ejemplo de interpretación

Entrada:

```text
van a llegar
```

Resultado:

```text
Auxiliar: ir
Principal: llegar
Raiz base: lleg
Persona: 3
Numero: plural
Tiempo posible: futuro_perifrastico
Requiere contexto: true
```

Los tokens de las construcciones verbales se
conservan para las siguientes fases del proyecto.

Las construcciones reconocidas representan posibles
interpretaciones que requieren análisis contextual.

## Integración de los módulos

El módulo analisis_palabras.nim integra:

1. Normalización.
2. Análisis léxico.
3. Reconocimiento numérico.
4. Evaluación ortográfica.
5. Análisis morfológico.
6. Reconocimiento de perífrasis.

La función principal del módulo es analizarTexto.

Esta función devuelve una estructura ResultadoAnalisis.

### Estructura ResultadoAnalisis

| Campo | Descripción |
|---|---|
| original | Texto ingresado por el usuario |
| normalizado | Texto después de la normalización |
| tokens | Tokens con sus posiciones |
| numeros | Interpretaciones numéricas |
| palabras | Evaluaciones ortográficas y morfológicas |
| perifrasis | Construcciones verbales reconocidas |

### Estructura AnalisisPalabra

Cada palabra analizada contiene:

| Campo | Descripción |
|---|---|
| indiceToken | Índice del token dentro de la oración |
| token | Información léxica y posiciones |
| correccion | Resultado de la evaluación ortográfica |
| interpretaciones | Posibles interpretaciones verbales |

Las conjugaciones generadas por la morfología
se incorporan al vocabulario del corrector.

Esto permite conservar formas verbales válidas
y generar sugerencias para posibles errores.

### Flujo de procesamiento

```text
Texto original
      |
Normalización
      |
Analizador léxico
      |
Tokens y posiciones
      |
      +-- Reconocimiento numérico
      |
      +-- Corrector ortográfico
      |
      +-- Morfología verbal
      |
      +-- Perífrasis verbales
      |
ResultadoAnalisis
      |
Correcciones aceptadas, cuando corresponda
      |
Nuevo análisis del texto corregido
      |
Analizador sintáctico
```

El analizador sintáctico corresponde a la siguiente
fase del proyecto.

### Ejemplo de integración

Entrada:

```text
¿Cuándo van a llegar treinta y dos?
```

Texto normalizado:

```text
¿ cuándo van a llegar treinta y dos ?
```

Tokens:

| Índice | Lexema |
|---:|---|
| 0 | ¿ |
| 1 | cuándo |
| 2 | van |
| 3 | a |
| 4 | llegar |
| 5 | treinta |
| 6 | y |
| 7 | dos |
| 8 | ? |

Cantidad reconocida:

```text
treinta y dos = 32
```

Construcción verbal:

```text
van a llegar
Auxiliar: ir
Principal: llegar
Raiz base: lleg
Persona: 3
Numero: plural
Tiempo posible: futuro_perifrastico
```

El resultado conserva los tokens, las cantidades
y las interpretaciones para el análisis sintáctico.

## Registro de correcciones

El módulo registro_correcciones.nim permite aplicar
y almacenar las correcciones aceptadas.

Las funciones principales son:

- aplicarCorrecciones.
- guardarCorrecciones.

El módulo verifica que los reemplazos seleccionados
pertenezcan a los candidatos del corrector.

También permite:

- Conservar las palabras válidas.
- Rechazar correcciones no permitidas.
- Evitar selecciones duplicadas.
- Conservar las posiciones Unicode.
- Mantener el texto original.
- Mantener el texto normalizado.
- Almacenar el texto corregido.
- Registrar las correcciones en SQLite.
- Registrar las trazas del procesamiento.
- Utilizar transacciones.
- Evitar registros duplicados.

### Estructura SeleccionCorreccion

| Campo | Descripción |
|---|---|
| indiceToken | Índice de la palabra que se desea corregir |
| reemplazo | Candidato seleccionado |

### Estructura CorreccionAceptada

| Campo | Descripción |
|---|---|
| indiceToken | Índice del token corregido |
| inicio | Posición inicial |
| fin | Posición final exclusiva |
| original | Palabra antes de corregir |
| reemplazo | Palabra corregida |
| distancia | Distancia utilizada por el corrector |

### Estructura ResultadoCorrecciones

| Campo | Descripción |
|---|---|
| textoCorregido | Texto resultante |
| correcciones | Correcciones aceptadas y aplicadas |

### Ejemplo de corrección aceptada

Texto original:

```text
año aguat envio
```

Texto corregido:

```text
año agua envió
```

Correcciones registradas:

| Original | Reemplazo | Inicio | Fin | Distancia |
|---|---|---:|---:|---:|
| aguat | agua | 4 | 9 | 1 |
| envio | envió | 10 | 15 | 0 |

La distancia de envio a envió es cero porque
corresponde a una equivalencia sin tildes.

Las posiciones corresponden al texto normalizado
antes de aplicar las correcciones.

Si se analiza nuevamente el texto corregido,
se generan posiciones correspondientes a ese
nuevo texto.

### Almacenamiento en SQLite

Se utilizan las tablas existentes:

- preguntas: conserva el texto original, normalizado
  y corregido.

- correcciones: registra las palabras modificadas,
  las posiciones y la distancia.

- trazas: registra las fases del procesamiento.

La pregunta permanece en estado pendiente para
que pueda ser utilizada por las siguientes fases.

Las operaciones de almacenamiento se realizan dentro
de una transacción.

Si ocurre un error, los cambios realizados dentro
de la transacción se deshacen.

No se realizan sustituciones automáticas.

Las correcciones deben ser seleccionadas de manera
explícita antes de aplicarse y almacenarse.

## Módulos desarrollados

| Archivo | Responsabilidad |
|---|---|
| axios.nim | Programa principal |
| base_datos.nim | Conexión y consultas a SQLite |
| normalizador.nim | Normalización y claves de búsqueda |
| numeros.nim | Reconocimiento y composición numérica |
| lexico.nim | AFD léxico y generación de tokens |
| numeros_en_texto.nim | Reconocimiento de números en oraciones |
| levenshtein.nim | Distancia entre palabras |
| corrector.nim | Evaluación y sugerencias ortográficas |
| morfologia.nim | Análisis morfológico regular e irregular |
| perifrasis.nim | Reconocimiento de perífrasis verbales |
| analisis_palabras.nim | Integración de los módulos de análisis |
| registro_correcciones.nim | Aplicación y registro de correcciones |

## Estructura de los archivos de Natalia

```text
axios/
├── BD/
│   ├── inicializar.sql
│   ├── numeros_v1.sql
│   ├── morfologia_v1.sql
│   ├── morfologia_v2.sql
│   └── morfologia_v3.sql
├── docs/
│   └── BITACORA.MD
├── src/
│   ├── axios.nim
│   ├── base_datos.nim
│   ├── normalizador.nim
│   ├── numeros.nim
│   ├── lexico.nim
│   ├── numeros_en_texto.nim
│   ├── levenshtein.nim
│   ├── corrector.nim
│   ├── morfologia.nim
│   ├── perifrasis.nim
│   ├── analisis_palabras.nim
│   ├── registro_correcciones.nim
│   ├── prueba_bd.nim
│   ├── prueba_registro.nim
│   ├── prueba_numeros.nim
│   ├── prueba_composicion.nim
│   ├── prueba_lexico.nim
│   ├── prueba_numeros_texto.nim
│   ├── prueba_levenshtein.nim
│   ├── prueba_corrector.nim
│   ├── prueba_morfologia.nim
│   ├── prueba_morfologia_irregular.nim
│   ├── prueba_perifrasis.nim
│   ├── prueba_integracion.nim
│   └── prueba_correcciones.nim
└── README.md
```

La estructura anterior muestra los archivos relacionados
con la fase de normalización y análisis de palabras.

El repositorio puede contener otros archivos de
los demás integrantes del equipo.

## Pruebas

Las pruebas deben ejecutarse desde la carpeta axios.

### Conexión con SQLite

```sh
nim c -r src/prueba_bd.nim BD/BaseAxios_verificada.db
```

### Registro de preguntas

Esta prueba realiza registros en SQLite.

Se recomienda utilizar una copia temporal de la base.

```powershell
$rutaPrueba = Join-Path $env:TEMP ("axios_prueba_" + [guid]::NewGuid().ToString() + ".db")
$rutaPrueba = $rutaPrueba.Replace('\', '/')
sqlite3 BD/BaseAxios_verificada.db ".backup '$rutaPrueba'"
nim c -r src/prueba_registro.nim "$rutaPrueba"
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

Resultado:

```text
Pruebas de Levenshtein: OK
```

### Corrector ortográfico

```sh
nim c -r src/prueba_corrector.nim BD/BaseAxios_verificada.db
```

Resultado:

```text
Pruebas del corrector: OK
```

### Morfología verbal regular

```sh
nim c -r src/prueba_morfologia.nim BD/BaseAxios_verificada.db
```

Resultado esperado:

```text
Reglas morfologicas: 72
Verbos regulares: 5
Formas generadas: 125
Pruebas de morfologia regular: OK
```

### Morfología verbal irregular

```sh
nim c -r src/prueba_morfologia_irregular.nim BD/BaseAxios_verificada.db
```

Resultado esperado:

```text
Reglas morfologicas: 252
Registros verbales: 300
Pruebas de morfologia irregular: OK
```

### Perífrasis verbales

```sh
nim c -r src/prueba_perifrasis.nim BD/BaseAxios_verificada.db
```

Resultado esperado:

```text
Pruebas de perifrasis verbales: OK
```

### Integración de los módulos

```sh
nim c -r src/prueba_integracion.nim BD/BaseAxios_verificada.db
```

Resultado esperado:

```text
Pruebas de integracion: OK
```

### Registro de correcciones

Para proteger los datos existentes, ejecutar las
pruebas utilizando una copia temporal de SQLite.

Desde PowerShell:

```powershell
$rutaPrueba = Join-Path $env:TEMP ("axios_prueba_" + [guid]::NewGuid().ToString() + ".db")
$rutaPrueba = $rutaPrueba.Replace('\', '/')
sqlite3 BD/BaseAxios_verificada.db ".backup '$rutaPrueba'"
nim c -r src/prueba_correcciones.nim "$rutaPrueba"
```

Resultado esperado:

```text
Original: año aguat envio
Corregido: año agua envió
Correcciones guardadas: 2
Pregunta ID: ...

Pruebas de registro de correcciones: OK
```

## Pruebas finales de regresión

Para verificar todos los módulos correspondientes
a Natalia, se pueden ejecutar las 13 pruebas
de manera consecutiva.

Primero se crea una copia temporal de SQLite para
proteger la base de datos utilizada durante el desarrollo.

```powershell
$rutaPrueba = Join-Path $env:TEMP ("axios_final_" + [guid]::NewGuid().ToString() + ".db")
$rutaPrueba = $rutaPrueba.Replace('\', '/')

sqlite3 BD/BaseAxios_verificada.db ".backup '$rutaPrueba'"

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $rutaPrueba)) {
    throw "No fue posible crear la copia de la base de datos"
}
```

Después se ejecuta el siguiente bloque:

```powershell
$pruebas = @(
    "prueba_bd",
    "prueba_registro",
    "prueba_numeros",
    "prueba_composicion",
    "prueba_lexico",
    "prueba_numeros_texto",
    "prueba_levenshtein",
    "prueba_corrector",
    "prueba_morfologia",
    "prueba_morfologia_irregular",
    "prueba_perifrasis",
    "prueba_integracion",
    "prueba_correcciones"
)

$exitosas = 0

foreach ($prueba in $pruebas) {

    Write-Host "`n===================================="
    Write-Host "Ejecutando: $prueba"
    Write-Host "===================================="

    if ($prueba -in @("prueba_lexico", "prueba_levenshtein")) {

        nim c -r "src/$prueba.nim"

    } else {

        nim c -r "src/$prueba.nim" "$rutaPrueba"

    }

    if ($LASTEXITCODE -ne 0) {

        Write-Host "ERROR EN: $prueba" -ForegroundColor Red
        break

    }

    $exitosas++

    Write-Host "PRUEBA EXITOSA: $prueba" -ForegroundColor Green
}

Write-Host "`nPruebas exitosas: $exitosas de $($pruebas.Count)"

if ($exitosas -eq $pruebas.Count) {

    Write-Host "TODAS LAS PRUEBAS FINALIZARON CORRECTAMENTE" -ForegroundColor Green

}
```

El resultado esperado es:

```text
Pruebas exitosas: 13 de 13
TODAS LAS PRUEBAS FINALIZARON CORRECTAMENTE
```

### Verificación posterior

Después de ejecutar las pruebas, abrir la copia
temporal de la base de datos:

```powershell
sqlite3 "$rutaPrueba"
```

Ejecutar:

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

También se puede comprobar la conservación de las
versiones del conocimiento:

```sql
SELECT
    v.nombre,
    COUNT(r.id) AS reglas
FROM versiones_conocimiento v
LEFT JOIN reglas r
    ON r.version_id = v.id
GROUP BY v.id, v.nombre
ORDER BY v.id;
```

Resultado esperado:

| Versión | Reglas |
|---|---:|
| inicial-1 | 32 |
| normalizacion-1 | 42 |
| numeros-1 | 105 |
| morfologia-1 | 177 |
| morfologia-2 | 357 |
| morfologia-3 | 361 |

Estado de las pruebas finales:
pendiente de confirmar la ejecución completa.

## Estado de las funcionalidades

### Responsabilidades de Natalia Velez Orjuela

#### Base de datos y conocimiento

- [x] Conectar Nim con SQLite.
- [x] Registrar preguntas y trazas.
- [x] Consultar el conocimiento por versiones.
- [x] Incorporar reglas de normalización.
- [x] Incorporar el vocabulario numérico.
- [x] Incorporar reglas morfológicas regulares.
- [x] Incorporar conjugaciones verbales explícitas.
- [x] Incorporar reglas de perífrasis verbales.
- [x] Conservar las versiones anteriores.

#### Normalización

- [x] Convertir mayúsculas a minúsculas.
- [x] Eliminar espacios sobrantes.
- [x] Separar signos de puntuación.
- [x] Aceptar entradas sin tildes.
- [x] Conservar las tildes del texto analizado.
- [x] Conservar la letra ñ.
- [x] Conservar el texto original.

#### Reconocimiento numérico

- [x] Reconocer palabras numéricas.
- [x] Convertir números escritos hasta 9999.
- [x] Reconocer números escritos con dígitos.
- [x] Identificar expresiones numéricas inválidas.
- [x] Conservar unidades numéricas ambiguas.
- [x] Reconocer números dentro de oraciones.

#### Análisis léxico

- [x] Implementar el AFD manual.
- [x] Reconocer palabras.
- [x] Reconocer números.
- [x] Reconocer signos.
- [x] Identificar elementos desconocidos.
- [x] Generar tokens con sus posiciones.
- [x] Utilizar caracteres Unicode.

#### Corrección ortográfica

- [x] Implementar la distancia de Levenshtein.
- [x] Consultar el vocabulario de SQLite.
- [x] Implementar el corrector ortográfico.
- [x] Conservar las palabras válidas del vocabulario.
- [x] Generar sugerencias de corrección.
- [x] Gestionar empates y ambigüedades.
- [x] Incorporar formas verbales al corrector.
- [x] Aplicar correcciones aceptadas.
- [x] Registrar correcciones en SQLite.
- [x] Registrar trazas de corrección.
- [x] Evitar correcciones duplicadas.
- [x] Utilizar transacciones.

#### Morfología verbal

- [x] Implementar la morfología verbal regular.
- [x] Implementar la morfología verbal irregular.
- [x] Identificar el infinitivo.
- [x] Identificar la raíz base.
- [x] Identificar la terminación cuando corresponde.
- [x] Identificar la persona.
- [x] Identificar el número.
- [x] Identificar el tiempo verbal.
- [x] Conservar interpretaciones morfológicas ambiguas.
- [x] Reconocer construcciones como "van a llegar".

#### Integración y entrega

- [x] Integrar los módulos de análisis de palabras.
- [x] Integrar la morfología con el corrector.
- [x] Definir la estructura ResultadoAnalisis.
- [x] Definir la estructura ResultadoCorrecciones.
- [x] Implementar pruebas individuales.
- [x] Implementar pruebas de integración.
- [x] Implementar pruebas de registro de correcciones.
- [x] Documentar los módulos desarrollados.
- [ ] Confirmar las 13 pruebas finales de regresión.
- [ ] Realizar la entrega formal a Santiago.

## Alcance y limitaciones

El reconocimiento numérico comprende cantidades
enteras entre 0 y 9999.

No se contempla todavía el reconocimiento de números
decimales, negativos o escritos con separadores de miles.

El análisis morfológico comprende los verbos del
vocabulario definido y cuatro tiempos del indicativo.

No constituye un analizador completo de todas las
conjugaciones del español.

Las formas irregulares conservan la raíz base asociada
al infinitivo, no necesariamente la raíz superficial
de la conjugación.

Las perífrasis implementadas corresponden a la
construcción ir + a + infinitivo, con el auxiliar
en presente o imperfecto.

El corrector utiliza un vocabulario limitado.
No constituye un diccionario completo del español.

Las sugerencias ortográficas y las ambigüedades
no se resuelven automáticamente.

Las correcciones deben ser aceptadas explícitamente.

Las posiciones de los tokens corresponden al texto
normalizado, no necesariamente al texto original.

Después de aplicar correcciones, es necesario analizar
nuevamente el texto corregido para obtener sus tokens
y posiciones actualizados.

La integración con el analizador sintáctico y el
resto del programa se realizará junto con los demás
integrantes del equipo.

## Entrega de Natalia al analizador sintáctico

La fase de normalización y análisis de palabras
proporciona las estructuras necesarias para que
Santiago pueda continuar con el análisis sintáctico.

La información entregada comprende:

- Texto original.
- Texto normalizado.
- Texto corregido, cuando corresponda.
- Tokens con sus posiciones.
- Tipos de tokens.
- Cantidades numéricas reconocidas.
- Evaluaciones y sugerencias ortográficas.
- Correcciones aceptadas.
- Interpretaciones morfológicas.
- Posibles perífrasis verbales.
- Ambigüedades detectadas.

### Módulos principales de la entrega

- analisis_palabras.nim
- registro_correcciones.nim

### Funciones principales

- analizarTexto.
- aplicarCorrecciones.
- guardarCorrecciones.

### Estructuras principales

- Token.
- NumeroEnTexto.
- ResultadoCorreccion.
- InterpretacionVerbal.
- InterpretacionPerifrasis.
- AnalisisPalabra.
- ResultadoAnalisis.
- SeleccionCorreccion.
- CorreccionAceptada.
- ResultadoCorrecciones.

### Ejemplo de utilización

```nim
import base_datos
import analisis_palabras

let db = abrirBase("BD/BaseAxios_verificada.db")

let versionId = obtenerVersion(db, "morfologia-3")

let normalizacion = cargarReglasNormalizacion(
  db,
  versionId
)

let numeros = cargarReglasNumericas(
  db,
  versionId
)

let morfologia = cargarReglasMorfologicas(
  db,
  versionId
)

let vocabulario = cargarVocabularioEspanol(
  db,
  versionId
)

let resultado = analizarTexto(
  "¿Cuándo van a llegar treinta y dos?",
  vocabulario,
  normalizacion,
  numeros,
  morfologia
)

echo resultado.normalizado

for token in resultado.tokens:
  echo token.lexema

cerrarBase(db)
```

El resultado puede ser utilizado por el analizador
sintáctico sin volver a implementar los módulos
de normalización y análisis de palabras.

Cuando se acepten correcciones ortográficas, se debe
analizar nuevamente el texto corregido antes de
continuar con las siguientes fases.

El análisis sintáctico, la gramática BNF, la
representación intermedia, la generación de
traducciones y su validación corresponden
a otras fases del proyecto.

## Documentación

La bitácora de decisiones se encuentra en:

```text
docs/BITACORA.MD
```

En ella se registran los problemas encontrados,
las alternativas, las decisiones, sus justificaciones
y los resultados de las pruebas realizadas.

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
| D011 | Reconocimiento de perífrasis verbales |
| D012 | Integración del análisis de palabras |
| D013 | Registro de correcciones ortográficas |
| D014 | Pruebas finales y entrega del análisis de palabras |

## Control de versiones

El proyecto utiliza Git para registrar los cambios
realizados durante el desarrollo.

Los cambios correspondientes a Natalia se integran
en la rama develop.

Los scripts SQL, módulos de Nim, archivos de prueba
y documentación deben mantenerse versionados.

Las bases de datos locales, los ejecutables y
los archivos temporales de pruebas no deben
incluirse en los commits.

## Tecnologías utilizadas

- Nim.
- Nimble.
- SQLite.
- db_connector.
- Git.
- GitHub.
- Markdown.

## Responsable de la fase

Natalia Velez Orjuela.

Responsabilidades:

Base de datos, reglas del conocimiento en español,
normalización, reconocimiento numérico, análisis léxico,
corrección ortográfica, morfología verbal, perífrasis,
registro de correcciones e integración del análisis
de palabras.