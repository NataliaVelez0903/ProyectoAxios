# Proyecto Axios

Proyecto de Procesadores de Lenguaje desarrollado en Nim, que utiliza SQLite para almacenar el conocimiento y las reglas necesarias para la traducción del español a Kethari y Ozh.

## Estado actual

El programa se conecta a SQLite, registra preguntas y normaliza mayúsculas, espacios y signos mediante reglas versionadas. Conserva las tildes en el texto analizado y genera una clave de búsqueda sin acentos, manteniendo la ñ.

El módulo numérico reconoce cantidades escritas en español entre 0 y 9999, identifica expresiones inválidas y conserva las ambigüedades. El analizador léxico utiliza un AFD construido manualmente y registra las posiciones de los tokens.

Se implementaron la distancia de Levenshtein, el corrector ortográfico, la morfología verbal regular e irregular y el reconocimiento de perífrasis verbales del tipo ir + a + infinitivo. Los módulos se han probado de manera independiente y se integraron mediante analisis_palabras.nim.

La integración reúne el texto original y normalizado, los tokens, las cantidades, las sugerencias ortográficas, las interpretaciones verbales y las perífrasis. El módulo registro_correcciones.nim permite aplicar y almacenar las correcciones aceptadas. Las 13 pruebas finales de regresión finalizaron sin errores, tanto antes de la reorganización (D014) como después de separar el código fuente, las pruebas y los ejecutables (D015). La implementación de Natalia Velez Orjuela está terminada dentro del alcance definido; queda pendiente la entrega formal a Santiago.

## Requisitos

- Nim.
- Nimble.
- SQLite.
- Paquete db_connector.

Para instalar el conector:

```sh
nimble install db_connector
```

## Estructura del proyecto

La carpeta de trabajo para compilar y ejecutar es `axios`, ubicada dentro del repositorio ProyectoFinal.

```text
axios/
├── BD/                       # Scripts SQL, manual y base local
├── build/                    # Ejecutables generados (local)
├── docs/
│   └── BITACORA.MD
├── respaldos/                # Bases antiguas (local)
├── src/                      # Código fuente
│   ├── analisis_palabras.nim
│   ├── axios.nim
│   ├── base_datos.nim
│   ├── corrector.nim
│   ├── levenshtein.nim
│   ├── lexico.nim
│   ├── morfologia.nim
│   ├── normalizador.nim
│   ├── numeros.nim
│   ├── numeros_en_texto.nim
│   ├── perifrasis.nim
│   └── registro_correcciones.nim
├── tests/                    # 13 archivos prueba_*.nim
├── .gitignore
├── nim.cfg
└── README.md
```

La base de trabajo local es `BD/BaseAxios_verificada.db`. Las bases anteriores `BaseAxios.db` y `BaseAxios_verificacion.db` se conservan en `respaldos/`. Las bases locales y los ejecutables no se incluyen en los nuevos commits; cada integrante puede crear una base a partir de los scripts SQL.

### Configuración de Nim

El archivo `nim.cfg` ubicado en `axios/` contiene:

```text
--path:"src"
--outdir:"build"
```

Desde `axios`, crear la carpeta de salida si todavía no existe (por ejemplo, después de clonar el repositorio):

```powershell
New-Item -ItemType Directory -Force -Path build
```

La configuración permite importar módulos desde `src` al compilar las pruebas ubicadas en `tests`, y dirige los ejecutables a `build`. No modifica los algoritmos. No es necesario versionar las carpetas locales `build` y `respaldos`.

## Ejecución

Desde la carpeta axios:

```sh
nim c -r src/axios.nim BD/BaseAxios_verificada.db morfologia-3
```

El programa principal solicita una pregunta, conserva su texto original, realiza la normalización y registra el resultado en SQLite. Los módulos de Natalia se integran mediante analisis_palabras.nim y se prueban con prueba_integracion.nim. El comando del programa principal no implica que todas las fases estén conectadas a la consola.

## Base de datos SQLite

Los scripts de creación y los datos iniciales se encuentran en BD.

### Creación de la base de datos

Desde la carpeta axios/BD:

```sh
sqlite3 BaseAxios.db
```

Dentro de SQLite:

```text
.bail on
.read inicializar.sql
```

Este procedimiento requiere una base nueva. No debe repetirse sobre una base ya cargada. Los archivos se deben conservar en UTF-8. La carga del manual utiliza readfile(), disponible en la consola SQLite.

Si se utiliza BaseAxios.db en lugar de BaseAxios_verificada.db, se debe ajustar la ruta en los comandos de ejecución y pruebas.

### Verificación

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

La primera consulta debe devolver ok y la segunda no debe devolver ninguna fila.

### Versiones del conocimiento

| Versión | Entradas léxicas | Dígitos | Reglas |
|---|---:|---:|---:|
| inicial-1 | 104 | 16 | 32 |
| normalizacion-1 | 104 | 16 | 42 |
| numeros-1 | 104 | 16 | 105 |
| morfologia-1 | 104 | 16 | 177 |
| morfologia-2 | 104 | 16 | 357 |
| morfologia-3 | 104 | 16 | 361 |

Los conteos de las versiones morfológicas corresponden a la estructura de los scripts de carga; pueden verificarse mediante consultas a SQLite.

- inicial-1: vocabulario y reglas iniciales de Kethari y Ozh.
- normalizacion-1: reglas de normalización del español.
- numeros-1: vocabulario numérico del español y límites admitidos.
- morfologia-1: 72 reglas de conjugación verbal regular.
- morfologia-2: 12 reglas de clasificación verbal y 168 conjugaciones explícitas.
- morfologia-3: cuatro reglas para reconocer ir + a + infinitivo.

La base contiene 15 tablas, incluyendo almacenamiento para fuentes, versiones, preguntas, correcciones, traducciones, trazas y cargas. Las nuevas reglas se incorporan mediante versiones del conocimiento, conservando las versiones anteriores.

## Normalización y análisis de palabras

### Normalización

- Conversión de mayúsculas a minúsculas.
- Eliminación de espacios sobrantes.
- Tratamiento de signos de puntuación.
- Generación de claves de búsqueda sin tildes, conservando la ñ.
- Manejo de caracteres Unicode.
- Conservación del texto original.

### Reconocimiento numérico

- Reconocimiento del vocabulario y límites numéricos desde SQLite.
- Conversión de números escritos en letras entre 0 y 9999.
- Validación de expresiones numéricas y conservación de unidades ambiguas.
- Reconocimiento de cantidades escritas con letras y dígitos dentro de oraciones.
- Conservación de tokens, posiciones e interpretaciones separadas.
- Clasificación de cantidades válidas, ambiguas y no convertidas.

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

Ejemplos dentro de oraciones:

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

Los tokens no se reemplazan por los valores numéricos. Las interpretaciones se conservan por separado. No se agrupan automáticamente cantidades con separadores de miles.

### Analizador léxico

El analizador utiliza un autómata finito determinista construido manualmente en Nim.

| Tipo | Descripción |
|---|---|
| tkPalabra | Palabras formadas por letras |
| tkNumero | Cantidades escritas con dígitos |
| tkSigno | Signos de puntuación reconocidos |
| tkDesconocido | Caracteres o combinaciones no reconocidas |

Cada token contiene tipo, lexema, posición inicial y posición final. Las posiciones comienzan en cero y el extremo final es exclusivo. Se calculan con caracteres Unicode sobre el texto normalizado, no sobre el original.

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

Se implementó manualmente mediante programación dinámica. Calcula la cantidad mínima de inserciones, eliminaciones y sustituciones necesarias para transformar una palabra en otra. Utiliza caracteres Unicode.

| Palabra original | Comparación | Distancia |
|---|---|---:|
| agua | agua | 0 |
| aguat | agua | 1 |
| llegn | llegan | 1 |
| caza | casa | 1 |
| agau | agua | 2 |
| camion | camión | 1 |
| ano | año | 1 |

Una distancia pequeña no significa necesariamente que una palabra deba corregirse.

### Corrector ortográfico

Utiliza el vocabulario español y numérico almacenado en SQLite y la distancia de Levenshtein.

1. Busca coincidencias exactas.
2. Busca equivalencias mediante claves sin tildes.
3. Calcula la distancia de Levenshtein.
4. Conserva los candidatos con menor distancia.
5. Identifica sugerencias únicas y empates.

| Longitud de la palabra | Distancia máxima |
|---|---:|
| 1 a 3 caracteres | 0 |
| 4 a 7 caracteres | 1 |
| 8 caracteres o más | 2 |

| Estado | Descripción |
|---|---|
| ecValida | Coincidencia exacta |
| ecEquivalente | Coincidencia mediante clave sin tildes |
| ecSugerida | Un candidato cercano |
| ecAmbigua | Varios candidatos |
| ecDesconocida | No se encontraron candidatos |

El corrector no realiza sustituciones automáticas. Conserva palabras válidas y mantiene las alternativas cuando hay empates. La ausencia de una palabra en el vocabulario no implica necesariamente que esté mal escrita.

En las pruebas con numeros-1 se cargaron 99 palabras. El módulo integrado amplía el vocabulario con las conjugaciones generadas y el enlace de las perífrasis, sin sustituir automáticamente las palabras.

### Morfología verbal

El analizador identifica la forma verbal, infinitivo, raíz base, terminación cuando corresponde, persona, número, tiempo y coincidencia exacta o sin tildes.

Se reconocen infinitivos y cuatro tiempos del indicativo: presente, pretérito perfecto simple, pretérito imperfecto y futuro simple.

#### Morfología regular

Las terminaciones se almacenan en SQLite mediante 72 reglas de los grupos ar, er e ir. Los verbos regulares actuales son:

| Infinitivo | Raíz base |
|---|---|
| escuchar | escuch |
| esperar | esper |
| hablar | habl |
| llegar | lleg |
| visitar | visit |

También se contempla el ajuste ortográfico de llegar a llegué.

#### Morfología irregular

Las formas especiales se almacenan explícitamente en SQLite.

| Infinitivo | Presente | Pretérito | Futuro |
|---|---|---|---|
| enviar | envío | envié | enviaré |
| estar | estoy | estuve | estaré |
| querer | quiero | quise | querré |
| ser | soy | fui | seré |
| venir | vengo | vine | vendré |
| ver | veo | vi | veré |
| ir | voy | fui | iré |

Enviar se almacena explícitamente por sus particularidades de acentuación. Ir se incorpora como conocimiento morfológico para reconocer construcciones verbales, sin agregar una traducción inexistente al diccionario.

Las formas explícitas conservan la raíz base registrada para el infinitivo y no inventan una segmentación superficial. La clasificación y las conjugaciones se consultan desde SQLite. Se generan 300 registros morfológicos correspondientes a 12 infinitivos y sus conjugaciones.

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

#### Ambigüedades morfológicas

| Entrada | Posibles interpretaciones |
|---|---|
| hablamos | Presente o pretérito de hablar |
| fui | Pretérito de ser o ir |
| envio | Presente o pretérito de enviar |
| llego | Presente de llegar o pretérito sin tilde |

Las interpretaciones se conservan sin seleccionar automáticamente una de ellas. El alcance comprende el vocabulario actual y los tiempos definidos; no todas las conjugaciones del español.

### Perífrasis verbales

El módulo perifrasis.nim reconoce la posible construcción ir + a + infinitivo mediante reglas almacenadas en morfologia-3. El auxiliar puede estar en presente o imperfecto.

| Entrada | Principal | Persona | Número | Interpretación temporal posible |
|---|---|---:|---|---|
| voy a llegar | llegar | 1 | Singular | Futuro perifrástico |
| vas a hablar | hablar | 2 | Singular | Futuro perifrástico |
| va a enviar | enviar | 3 | Singular | Futuro perifrástico |
| vamos a escuchar | escuchar | 1 | Plural | Futuro perifrástico |
| van a venir | venir | 3 | Plural | Futuro perifrástico |
| van a llegar | llegar | 3 | Plural | Futuro perifrástico |
| iban a llegar | llegar | 3 | Plural | Prospectivo pasado |

Se conservan el auxiliar, el principal, la persona, el número, el tiempo, las posiciones y el intervalo de tokens (extremo final exclusivo). La propiedad requiereContexto indica que la interpretación debe evaluarse posteriormente. No se reemplazan ni eliminan los tokens originales.

### Integración del análisis de palabras

El módulo analisis_palabras.nim expone la función analizarTexto, que reúne las fases de entrada. ResultadoAnalisis contiene los siguientes campos:

| Campo | Contenido |
|---|---|
| original | Texto original |
| normalizado | Texto normalizado |
| tokens | Tokens y posiciones Unicode |
| numeros | Cantidades y sus estados |
| palabras | Evaluaciones ortográficas e interpretaciones verbales asociadas a cada token |
| perifrasis | Posibles construcciones verbales |

El análisis conserva las ambigüedades de formas como fui, hablamos y envio. Las sugerencias no se aplican automáticamente. Las posiciones corresponden al texto normalizado, desde cero y con extremo final exclusivo.

La prueba de integración finalizó correctamente. La persistencia de las correcciones aceptadas se comprobó mediante prueba_correcciones.nim.

## Registro de correcciones

El módulo registro_correcciones.nim aplica exclusivamente las correcciones aceptadas explícitamente. No modifica las palabras reconocidas como válidas ni resuelve empates automáticamente.

- aplicarCorrecciones: construye el texto corregido a partir de ResultadoAnalisis y las selecciones aceptadas, sin modificar el análisis original.
- guardarCorrecciones: registra el texto corregido, las correcciones y la traza en SQLite mediante una transacción. Rechaza preguntas incompatibles o ya corregidas.

### Estructuras

| Estructura | Campos |
|---|---|
| SeleccionCorreccion | indiceToken, reemplazo |
| CorreccionAceptada | indiceToken, inicio, fin, original, reemplazo, distancia |
| ResultadoCorrecciones | textoCorregido, correcciones |

Se utilizan las tablas preguntas, correcciones y trazas existentes, sin crear nuevas tablas ni modificar las versiones del conocimiento. Se conserva el texto original y normalizado; el texto corregido se almacena por separado. La pregunta permanece pendiente para las siguientes fases.

### Ejemplo comprobado

Texto original: `año aguat envio`

Texto corregido: `año agua envió`

| Original | Reemplazo | Inicio | Fin | Distancia |
|---|---|---:|---:|---:|
| aguat | agua | 4 | 9 | 1 |
| envio | envió | 10 | 15 | 0 |

La distancia cero corresponde a la equivalencia de claves sin tildes, no a la distancia Levenshtein entre las grafías originales. Las posiciones son Unicode sobre el texto normalizado previo a la corrección, desde cero y con extremo final exclusivo. Tras aceptar las correcciones se debe analizar nuevamente el texto corregido para obtener posiciones e interpretaciones actualizadas.

## Módulos desarrollados

| Archivo | Responsabilidad |
|---|---|
| axios.nim | Programa principal |
| base_datos.nim | Conexión y consultas a SQLite |
| normalizador.nim | Normalización y claves de búsqueda |
| numeros.nim | Reconocimiento y composición numérica |
| lexico.nim | AFD léxico y generación de tokens |
| numeros_en_texto.nim | Cantidades dentro de oraciones |
| levenshtein.nim | Distancia entre palabras |
| corrector.nim | Evaluación y sugerencias ortográficas |
| morfologia.nim | Análisis verbal regular e irregular |
| perifrasis.nim | Reconocimiento de perífrasis verbales |
| analisis_palabras.nim | Integración de las fases de análisis de entrada |
| registro_correcciones.nim | Aplicación y persistencia de correcciones aceptadas |

## Pruebas

Ejecutar desde la carpeta axios. Las pruebas ahora están en `tests/`; `nim.cfg` configura las rutas de módulos y ejecutables. Para proteger la base principal, usar una copia temporal de SQLite durante toda la regresión. En PowerShell:

```powershell
$rutaPrueba = Join-Path $env:TEMP ("axios_final_" + [guid]::NewGuid().ToString() + ".db")
$rutaPrueba = $rutaPrueba.Replace('\', '/')
sqlite3 BD/BaseAxios_verificada.db ".backup '$rutaPrueba'"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $rutaPrueba)) {
    throw "No se pudo crear la copia de la base de datos"
}
```

Las pruebas de conexión y registro son interactivas. Para una comprobación funcional, ingresar una palabra conocida y una pregunta no vacía.

### Conexión con SQLite y registro de preguntas

```powershell
nim c -r tests/prueba_bd.nim "$rutaPrueba"
nim c -r tests/prueba_registro.nim "$rutaPrueba"
```

### Vocabulario y composición numérica

```powershell
nim c -r tests/prueba_numeros.nim "$rutaPrueba"
nim c -r tests/prueba_composicion.nim "$rutaPrueba"
```

### Analizador léxico y números en oraciones

```powershell
nim c -r tests/prueba_lexico.nim
nim c -r tests/prueba_numeros_texto.nim "$rutaPrueba"
```

### Levenshtein y corrector ortográfico

```powershell
nim c -r tests/prueba_levenshtein.nim
nim c -r tests/prueba_corrector.nim "$rutaPrueba"
```

### Morfología regular, irregular y perífrasis

```powershell
nim c -r tests/prueba_morfologia.nim "$rutaPrueba"
nim c -r tests/prueba_morfologia_irregular.nim "$rutaPrueba"
nim c -r tests/prueba_perifrasis.nim "$rutaPrueba"
```

### Integración de los módulos de análisis

```powershell
nim c -r tests/prueba_integracion.nim "$rutaPrueba"
```

Resultado observado: Pruebas de integracion: OK.

### Registro de correcciones

```powershell
nim c -r tests/prueba_correcciones.nim "$rutaPrueba"
```

Resultado observado:

```text
Original: año aguat envio
Corregido: año agua envió
Correcciones guardadas: 2
Pregunta ID: 11
Pruebas de registro de correcciones: OK
```

El identificador 11 corresponde a la copia temporal utilizada en la regresión y puede variar en otras ejecuciones.

## Pruebas finales de regresión — D014

La ejecución del 24 de noviembre de 2026 registró los siguientes resultados en Nim 2.2.12, SQLite y Windows:

| Prueba | Estado |
|---|---|
| prueba_bd | OK |
| prueba_registro | OK |
| prueba_numeros | OK |
| prueba_composicion | OK |
| prueba_lexico | OK |
| prueba_numeros_texto | OK |
| prueba_levenshtein | OK |
| prueba_corrector | OK |
| prueba_morfologia | OK |
| prueba_morfologia_irregular | OK |
| prueba_perifrasis | OK |
| prueba_integracion | OK |
| prueba_correcciones | OK |

**Resultado: 13 de 13 pruebas finalizaron con código de salida exitoso.** No hubo pruebas fallidas. Las dos primeras recibieron entradas vacías en la ejecución registrada; posteriormente se solicitó repetirlas con datos no vacíos y revisar la integridad, las claves foráneas, las versiones de SQLite y Git. La responsable confirmó haber terminado esas comprobaciones complementarias, aunque sus salidas no se adjuntaron al registro disponible.

### Repetir la regresión

Después de crear la copia temporal indicada en la sección de pruebas, ejecutar:

```powershell
$pruebas = @(
    "prueba_bd", "prueba_registro", "prueba_numeros",
    "prueba_composicion", "prueba_lexico", "prueba_numeros_texto",
    "prueba_levenshtein", "prueba_corrector", "prueba_morfologia",
    "prueba_morfologia_irregular", "prueba_perifrasis",
    "prueba_integracion", "prueba_correcciones"
)
$resultados = @()
foreach ($prueba in $pruebas) {
    if ($prueba -eq "prueba_bd") {
        "agua" | nim c -r "tests/$prueba.nim" "$rutaPrueba"
    } elseif ($prueba -eq "prueba_registro") {
        "Cuando van a llegar ustedes" | nim c -r "tests/$prueba.nim" "$rutaPrueba"
    } elseif ($prueba -in @("prueba_lexico", "prueba_levenshtein")) {
        nim c -r "tests/$prueba.nim"
    } else {
        nim c -r "tests/$prueba.nim" "$rutaPrueba"
    }
    $codigo = $LASTEXITCODE
    $resultados += [PSCustomObject]@{
        Prueba = $prueba
        Estado = $(if ($codigo -eq 0) { "OK" } else { "ERROR" })
    }
}
$resultados | Format-Table -AutoSize
$exitosas = @($resultados | Where-Object { $_.Estado -eq "OK" }).Count
Write-Host "Pruebas exitosas: $exitosas de $($pruebas.Count)"
```

El bloque incluye entradas no vacías para las dos pruebas interactivas. El código de salida permite comprobar la ejecución; revisar también las salidas de esas dos pruebas.

Después, verificar la copia temporal:

```powershell
sqlite3 "$rutaPrueba"
```

```sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
SELECT v.nombre, COUNT(r.id) AS reglas
FROM versiones_conocimiento v
LEFT JOIN reglas r ON r.version_id = v.id
GROUP BY v.id, v.nombre
ORDER BY v.id;
```

Se espera `ok`, ninguna fila de claves foráneas y los conteos de las seis versiones descritas anteriormente. No volver a ejecutar los scripts de inicialización sobre la base existente.

## Regresión después de la reorganización — D015

El 24 de noviembre de 2026 se movieron los 13 archivos de prueba a `tests/`, se separaron los ejecutables en `build/` y se conservaron las bases anteriores en `respaldos/`. Se retiraron archivos vacíos y un ejecutable antiguo de la estructura duplicada del repositorio. Los scripts de SQLite permanecieron en `BD/` para conservar las rutas de inicialización.

La prueba de integración volvió a finalizar correctamente. La ejecución posterior de la regresión con las nuevas rutas reportó:

```text
Pruebas exitosas: 13 de 13
```

La regresión se realizó con el procedimiento de copia temporal y el bloque actualizado de pruebas indicado anteriormente. El resultado confirma 13 procesos con código de salida exitoso. No se agregaron funcionalidades ni se cambiaron los algoritmos de análisis. El commit de reorganización y su publicación deben verificarse con Git.

## Estado de las funcionalidades — Natalia

- [x] Conectar Nim con SQLite.
- [x] Registrar preguntas y trazas de normalización.
- [x] Normalizar mayúsculas, espacios, tildes y signos.
- [x] Incorporar vocabulario numérico en SQLite.
- [x] Convertir números escritos en letras hasta 9999.
- [x] Implementar el AFD léxico manual.
- [x] Generar tokens con posiciones.
- [x] Reconocer números en oraciones.
- [x] Implementar Levenshtein.
- [x] Implementar el corrector y gestionar empates.
- [x] Implementar morfología verbal regular e irregular.
- [x] Identificar raíz base, persona, número y tiempo.
- [x] Incorporar reglas morfológicas y conjugaciones explícitas en SQLite.
- [x] Conservar interpretaciones morfológicas ambiguas.
- [x] Reconocer construcciones como "van a llegar".
- [x] Incorporar las formas verbales válidas al corrector.
- [x] Consolidar normalización, tokens, sugerencias, números y morfología.
- [x] Registrar las correcciones aceptadas.
- [x] Completar pruebas de integración de los módulos de análisis.
- [x] Completar pruebas del registro de correcciones y reanálisis.
- [x] Ejecutar las 13 pruebas finales de regresión.
- [x] Organizar código fuente, pruebas, ejecutables y respaldos.
- [x] Ejecutar las 13 pruebas con la nueva estructura.
- [x] Preparar la documentación para Santiago.
- [ ] Realizar y confirmar la entrega formal a Santiago.

## Alcance de la entrega de Natalia

La fase de normalización y análisis de palabras debe entregar al analizador sintáctico el texto normalizado, los tokens con posiciones, las cantidades numéricas, las sugerencias y correcciones aceptadas, las interpretaciones morfológicas, las posibles perífrasis y las ambigüedades.

El análisis sintáctico, la gramática BNF, la representación intermedia y la generación y validación de traducciones corresponden a otras fases del proyecto desarrolladas por el equipo.

### Interfaz para Santiago

El módulo analisis_palabras.nim expone analizarTexto y devuelve ResultadoAnalisis. El módulo registro_correcciones.nim expone aplicarCorrecciones y guardarCorrecciones, que devuelven ResultadoCorrecciones.

Ejemplo desde un archivo Nim ubicado en src, ejecutado desde axios:

```nim
import base_datos
import analisis_palabras

let db = abrirBase("BD/BaseAxios_verificada.db")
let versionId = obtenerVersion(db, "morfologia-3")
let normalizacion = cargarReglasNormalizacion(db, versionId)
let numeros = cargarReglasNumericas(db, versionId)
let morfologia = cargarReglasMorfologicas(db, versionId)
let vocabulario = cargarVocabularioEspanol(db, versionId)

let resultado = analizarTexto(
  "¿Cuándo van a llegar treinta y dos?",
  vocabulario, normalizacion, numeros, morfologia
)

for token in resultado.tokens:
  echo token.lexema

cerrarBase(db)
```

ResultadoAnalisis conserva original, normalizado, tokens, numeros, palabras y perifrasis. Cada AnalisisPalabra contiene indiceToken, token, correccion e interpretaciones. Las correcciones aceptadas se entregan por separado en ResultadoCorrecciones; si existen, se vuelve a analizar el texto corregido antes de entregarlo al analizador sintáctico.

### Alcance y limitaciones

- Cantidades enteras de 0 a 9999; no se agrupan separadores de miles ni se interpretan decimales o negativos como cantidades completas.
- Vocabulario limitado y 12 infinitivos con cuatro tiempos del indicativo. Por ejemplo, tener no forma parte del vocabulario morfológico actual y tenemos queda desconocida.
- Perífrasis ir + a + infinitivo con auxiliar en presente o imperfecto; requiere contexto.
- Las raíces de formas explícitas son bases del infinitivo, no necesariamente raíces superficiales.
- Las sugerencias no se aplican automáticamente y las ambigüedades se conservan.
- Las posiciones pertenecen al texto normalizado, no al texto original; después de corregir se generan posiciones nuevas.

La integración con el programa principal y las fases de los demás integrantes no se considera completada por estas pruebas.

## Documentación

La bitácora de decisiones se encuentra en docs/BITACORA.MD. Registra los problemas, alternativas, decisiones, justificaciones y resultados de las pruebas.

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
| D015 | Organización de archivos y regresión con las nuevas rutas |

## Control de versiones

Los cambios de Natalia se guardan en develop. Versionar los módulos Nim de `src/`, las pruebas de `tests/`, los scripts SQL, `nim.cfg`, `.gitignore` y la documentación. No incluir bases locales, respaldos, ejecutables ni archivos temporales. Antes de confirmar el commit de organización, revisar `git status --short` y `git diff --cached --stat`. La publicación en develop y la entrega formal a Santiago deben confirmarse.

## Tecnologías utilizadas

- Nim.
- SQLite.
- Git.
- Markdown.

## Responsable de la fase

Natalia Velez Orjuela — base de datos y reglas del español, normalización, números, análisis léxico, corrección ortográfica, morfología verbal, perífrasis e integración de las fases de entrada.
