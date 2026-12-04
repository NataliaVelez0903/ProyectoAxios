# Memoria Técnica — Proyecto "Expediente Axios"

**Asignatura:** Procesadores de Lenguaje — Universidad Autónoma de Manizales (UAM)
**Docente:** John Harold Morales Vélez
**Lenguaje y motor de datos:** Nim 2.2.12 (`std/*` + `db_connector/db_sqlite`) y SQLite 3
**Operación:** 100 % local y sin conexión (cero librerías de NLP, cero generadores de parsers, cero APIs externas)

---

## 1. Arquitectura General del Compilador-Traductor (Pipeline de 8 Fases)

El traductor de Expediente Axios sigue una arquitectura clásica de compilador retargetable (*front-end* de español → Representación Intermedia neutra → dos *back-ends* para Kethari y Ozh → verificación *Round-Trip* independiente), con **SQLite como fuente del léxico, los dígitos y las políticas lingüísticas configuradas**, y Nim como motor de análisis y generación. Algunas decisiones estructurales siguen formando parte del código.

```mermaid
flowchart LR
    IN["Entrada en español"] --> F1["1. Normalizador<br/>(normalizador.nim)"]
    F1 --> F2["2. AFD Léxico + Números<br/>(lexico.nim, numeros*.nim)"]
    F2 --> F3["3. Corrector Levenshtein<br/>(levenshtein.nim, corrector.nim)"]
    F3 --> F4["4. Morfología + Perífrasis<br/>(morfologia.nim, perifrasis.nim)"]
    F4 --> F5["5. Parser Descendente Recursivo<br/>(sintactico.nim)"]
    F5 --> F6["6. Representación Intermedia<br/>(representacion_intermedia.nim)"]
    F6 --> F7K["7a. Generador Kethari<br/>(generador_kethari.nim)"]
    F6 --> F7O["7b. Generador Ozh<br/>(generador_ozh.nim)"]
    F7K --> F8K["8a. Validador Kethari<br/>(validador_kethari.nim)"]
    F7O --> F8O["8b. Validador Ozh<br/>(validador_ozh.nim)"]
    F8K --> SEM["8. Comparación semántica con RI"]
    F8O --> SEM
    F6 --> SEM
    SEM --> OUT["Salida validada o diagnóstico"]
    DB[("SQLite Local<br/>versionado + trazas")] <--> F1
    DB <--> F3
    DB <--> F4
    DB <--> F5
    DB <--> F7K
    DB <--> F7O
    DB <--> F8K
    DB <--> F8O
```

### Cumplimiento estricto de las Tres Condiciones de Axios
1. **Ninguna pregunta se pierde:** `registrarPregunta` persiste el texto original antes de ejecutar la Fase 1 y el sistema procura responder con traducción validada o explicación detallada. Un error de ejecución puede interrumpir la respuesta.
2. **No se transmite nada que no pueda releerse:** la Fase 8 ejecuta `validador_kethari.nim` y `validador_ozh.nim` antes de contrastar sus tokens con la RI mediante `validador_semantico.nim`; además, el trigger SQLite `preguntas_completar` bloquea el estado `'completada'` si no existen ambas traducciones validadas.
3. **No se inventa nada:** el vocabulario, los dígitos y las políticas configuradas provienen de `entradas_lexicas`, `digitos` y `reglas` en SQLite; palabras desconocidas y usos principales del verbo `ir` se retienen en `motivosRetencion` y detienen ambos generadores.

---

## 2. Gramática BNF del Español (Fiel 1 a 1 a `src/sintaxis/sintactico.nim`)

El analizador sintáctico en `src/sintaxis/sintactico.nim` es un **analizador descendente recursivo** con retroceso LL (`guardar`/`restaurar`) donde cada no-terminal corresponde a un procedimiento dedicado:

```bnf
<oracion>                   ::= <pregunta>
                              | <afirmacion>
                              | <frase-nominal-aislada>

<pregunta>                  ::= [ "¿" ] <clausula-interrogativa> [ "?" ]
                              | [ "¿" ] <clausula-declarativa> "?"
                              | "¿" <clausula-declarativa> [ "?" ]

<clausula-interrogativa>    ::= <sintagma-interrogativo> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>
                              | <sintagma-interrogativo> <sujeto-preverbal> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>

<afirmacion>                ::= <clausula-declarativa> [ "." ]

<clausula-declarativa>      ::= <adverbios> <sujeto-preverbal> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>
                              | <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>

<frase-nominal-aislada>     ::= <sintagma-nominal> [ "." ]

<sintagma-interrogativo>    ::= [ <preposicion> ] <interrogativo>

<sujeto-preverbal>          ::= <pronombre>
                              | <sintagma-nominal>

<nucleo-verbal>             ::= [ <negacion-adverbio> ] [ <clitico> ] <forma-verbal-compuesta>

<forma-verbal-compuesta>    ::= <perifrasis>
                              | <forma-verbal>

<perifrasis>                ::= <auxiliar-ir> <enlace-a> <infinitivo>

<complementos-postverbales> ::= <adverbios> ( <complemento> <adverbios> )*

<complemento>               ::= [ <preposicion> ] <pronombre>
                              | [ <preposicion> ] <sintagma-nominal>

<sintagma-nominal>          ::= [ <determinante> ] [ <cantidad> ] <sustantivo>
                              | <posesivo> [ <cantidad> ] <sustantivo>
                              | <cantidad> <posesivo> <sustantivo>

<adverbios>                 ::= ( [ "," ] <adverbio> )*
```

### Mapa 1 a 1 entre producciones BNF y procedimientos Nim

| Producción BNF | Procedimiento en `src/sintaxis/sintactico.nim` |
|---|---|
| `<oracion>` | `parseOracion` |
| `<pregunta>` | `parsePregunta` |
| `<clausula-interrogativa>` | `parseClausulaInterrogativa` |
| `<afirmacion>` | `parseAfirmacion` |
| `<clausula-declarativa>` | `parseClausulaDeclarativa` |
| `<frase-nominal-aislada>` | `parseFraseNominalAislada` |
| `<sintagma-interrogativo>` | `parseSintagmaInterrogativo` |
| `<sujeto-preverbal>` | `parseSujetoPreverbal` |
| `<nucleo-verbal>` | `parseNucleoVerbal` |
| `<forma-verbal-compuesta>` | `parseFormaVerbalCompuesta` |
| `<perifrasis>` | `parsePerifrasis` |
| `<forma-verbal>` | `parseFormaVerbal` |
| `<complementos-postverbales>` | `parseComplementosPostverbales` |
| `<complemento>` | `parseComplementoUno` |
| `<sintagma-nominal>` | `parseSintagmaNominal` |
| `<cantidad>` / `<posesivo>` / `<pronombre>` / `<sustantivo>` | `parseCantidad`, `parsePosesivo`, `parsePronombre`, `parseSustantivo` |
| `<adverbios>` | `parseAdverbios` |

### Representación Intermedia neutra (`src/sintaxis/representacion_intermedia.nim`)
La RI almacena `tipo`, `sujeto: Entidad`, `verbo: VerboRI`, `objeto: Entidad`, `interrogativo`, `evidencia: EvidenciaSemantica`, `motivosRetencion` y `traza`. Al ubicar `cantidad`, `posesion` y `clusividad` **dentro de cada `Entidad`**, el árbol distingue sin ambigüedad entre modificadores del sujeto y del objeto (p. ej. *«Quince naves envían mensajes»* o *«Tu nave visita nuestro planeta»*).

---

## 3. Autómatas Finitos Deterministas (AFD) Léxicos

El sistema implementa tres AFD escritos a mano (sin generadores ni expresiones regulares): uno para español (`src/entrada/lexico.nim`), uno para Kethari (`src/validacion/validador_kethari.nim`) y uno para Ozh (`src/validacion/validador_ozh.nim`).

### 3.1 AFD Léxico del Español (`src/entrada/lexico.nim`)

```mermaid
stateDiagram-v2
    [*] --> eInicio
    eInicio --> eInicio : espacio
    eInicio --> ePalabra : letra Unicode
    eInicio --> eNumero : dígito 0-9
    eInicio --> eSigno : signo configurado en BD
    eInicio --> tkDesconocido : otro carácter

    ePalabra --> ePalabra : letra Unicode
    ePalabra --> eInvalido : dígito 0-9
    ePalabra --> tkPalabra : separador / fin

    eNumero --> eNumero : dígito 0-9
    eNumero --> eInvalido : letra Unicode
    eNumero --> tkNumero : separador / fin

    eSigno --> tkSigno : inmediato (1 carácter)

    eInvalido --> eInvalido : letra o dígito
    eInvalido --> tkDesconocido : separador / fin
```

| Estado | Carácter de entrada | Siguiente estado | Token emitido al cierre |
|---|---|---|---|
| `eInicio` | `isAlpha` (Unicode, incluye `á é í ó ú ü ñ`) | `ePalabra` | — |
| `eInicio` | `'0'..'9'` | `eNumero` | — |
| `eInicio` | Signo en `normalizacion.signo.*` (`¿ ? ¡ ! . , ; : -`) | `eSigno` | `tkSigno` (unitario) |
| `eInicio` | Otro carácter no blanco (ej. `@`) | `eInicio` | `tkDesconocido` |
| `ePalabra` | `isAlpha` / `'0'..'9'` / delimitador | `ePalabra` / `eInvalido` / fin | `tkPalabra` |
| `eNumero` | `'0'..'9'` / `isAlpha` / delimitador | `eNumero` / `eInvalido` / fin | `tkNumero` |
| `eInvalido` | `isAlpha` o `'0'..'9'` / delimitador | `eInvalido` / fin | `tkDesconocido` |

Cada token registra `(tipo, lexema, inicio, fin)` en índices de runas Unicode `[inicio, fin)` sobre el texto normalizado.

### 3.2 AFD Léxicos de Validación *Round-Trip* (Kethari y Ozh)

```mermaid
stateDiagram-v2
    [*] --> Inicio
    Inicio --> Palabra : letra válida del alfabeto destino
    Inicio --> Invalido : signo ¿? / dígito 0-9 / mayúscula / ajeno

    Palabra --> Palabra : letra válida
    Palabra --> Guion : separador '-' (de BD)
    Palabra --> Invalido : otro carácter

    Guion --> Compuesto : letra válida
    Guion --> Invalido : espacio / '-' / otro

    Compuesto --> Compuesto : letra válida
    Compuesto --> Guion : separador '-'
    Compuesto --> Invalido : otro carácter
```

- **Kethari:** alfabeto estrictamente en letras minúsculas sin `¿?` ni cifras arábigas; los lexemas compuestos con `-` solo se aceptan si decodifican un número válido en **base 6** (`vo, ti, ra, sel, mok, pai`) mediante `valorNumero`.
- **Ozh:** alfabeto incluye letras minúsculas Unicode (`ü`) y la pausa glotal `ʔ` (`U+0294`); los lexemas compuestos con `-` solo se aceptan si decodifican un número válido en **base 10** (`zu..hev`).

---

## 4. Modelo de Datos en SQLite y Versionado Histórico

El modelo relacional comprende **16 tablas** y **2 vistas históricas**, creadas de forma reproducible mediante `axios/BD/inicializar.sql`.

```mermaid
erDiagram
    versiones_conocimiento ||--o{ versiones_conocimiento : "version_padre_id"
    versiones_conocimiento ||--o{ entradas_lexicas : "version_id"
    versiones_conocimiento ||--o{ reglas : "version_id"
    versiones_conocimiento ||--o{ sistemas_numeracion : "version_id"
    versiones_conocimiento ||--o{ versiones_fuentes : "version_id"
    versiones_conocimiento ||--o{ preguntas : "version_id"
    versiones_conocimiento ||--o{ cargas : "version_id"
    versiones_conocimiento ||--o{ correcciones_lexicas : "version_id"

    fuentes ||--o{ entradas_lexicas : "fuente_id"
    fuentes ||--o{ reglas : "fuente_id"
    fuentes ||--o{ sistemas_numeracion : "fuente_id"
    fuentes ||--o{ digitos : "fuente_id"
    fuentes ||--o{ versiones_fuentes : "fuente_id"
    fuentes ||--o{ correcciones_lexicas : "fuente_id"

    conceptos ||--o{ entradas_lexicas : "concepto_id"
    conceptos ||--o{ correcciones_lexicas : "concepto_nuevo_id"

    entradas_lexicas ||--o{ entradas_categorias : "entrada_id"
    categorias_gramaticales ||--o{ entradas_categorias : "categoria_id"

    sistemas_numeracion ||--o{ digitos : "sistema_id"

    preguntas ||--o{ correcciones : "pregunta_id"
    preguntas ||--o{ traducciones : "pregunta_id"
    preguntas ||--o{ trazas : "pregunta_id"
```

### Justificación de tablas, vistas y triggers

| Objeto SQLite | Propósito técnico |
|---|---|
| `versiones_conocimiento` | Snapshots inmutables con `creada_en` (UTC) y `version_padre_id` (`inicial-1` → ... → `motor-1` → `carga-N-*`). Permite responder qué sabía el sistema en cualquier fecha. |
| `fuentes` y `versiones_fuentes` | Respaldan cada palabra/regla con su origen (`manual`, `senal`, `correccion`), día, voz y salida del decodificador. |
| `conceptos`, `entradas_lexicas`, `categorias_gramaticales`, `entradas_categorias` | Desacoplan el significado (`conceptos`) de las formas en `es`, `kethari` y `ozh`. Esto permite separar `teka` hacia `territorio_reclamado` en Kethari sin afectar `mak` (`tierra`) en Ozh. |
| `sistemas_numeracion`, `digitos` | Parametrizan base 6 (Kethari) y base 10 (Ozh), separador `-` y los 16 dígitos sin hardcoding. |
| `reglas` | Almacena reglas versionadas de normalización, números en español, morfología regular/irregular/perífrasis, ajustes ortográficos, sintaxis del español, orden SOV/VSO, afijos, evidenciales y clusividad. |
| `cargas` | Audita cada archivo procesado por `axios cargar` (`aplicada` o `rechazada`), incluyendo el texto íntegro original. |
| `correcciones_lexicas` | Registro explícito de cada corrección por lengua (`significado_anterior` → `significado_nuevo`) con referencia a versión anterior y nueva. |
| `preguntas`, `correcciones`, `traducciones`, `trazas` | Garantizan las 3 condiciones de Axios: persisten texto original, normalizado, corregido, RI, correcciones Levenshtein, traducciones con fecha de validación y las 8 trazas por pregunta. |
| `vista_versiones_vigencia`, `vista_lexico_historico` | Simplifican la consulta temporal de vigencia (`vigente_desde` / `vigente_hasta`) para `palabra <término> en <fecha>`. |
| Triggers `preguntas_crear_destinos`, `preguntas_insertar_pendientes`, `preguntas_completar` | Crean automáticamente los registros destino Kethari/Ozh e impiden a nivel de motor de BD completar una pregunta sin ambas traducciones validadas. |

---

## 5. Análisis de Errores, Ambigüedades y Casos Límite

| Escenario / Caso límite | Comportamiento del sistema | Módulo responsable |
|---|---|---|
| **Falta de tildes y signos** (`cuando vienen ustedes`, `¿Tu quieres aguat?`) | `corrector.nim` corrige equivalencias unívocas (`cuando` → `cuándo`) sin alterar palabras válidas; `sintactico.nim` desambigua `tu`/`tú` y `el`/`él` mediante retroceso LL (`<sintagma-nominal>` vs `<pronombre>`). | `corrector.nim`, `sintactico.nim` |
| **Falta de `ñ`** (`Esperamos un ano.`) | `normalizacion.tolerancia.ñ = n` permite sugerir `ano` → `año` (distancia 1) sin tocar la palabra válida `año` ni relajar el límite para palabras cortas arbitrarias (`xyz` sigue desconocida). | `normalizador.nim`, `corrector.nim` |
| **Empate singular/plural por typo** (`aguat` ↔ `agua`/`aguas`) | La revisión aplica solo equivalencias únicas o sugerencias autorizadas por `sintaxis.corrector.auto.*` en SQLite; los demás empates se conservan sin reemplazo automático. | `registro_correcciones.nim` |
| **Ambigüedad temporal/verbal** (`enviamos`, `hablamos`, `envio`, `fui`) | Se desambigua por concordancia sujeto-verbo y adverbios temporales (`ayer`, `antes`, `mañana`). Si persiste ambigüedad, se conserva en `verbo.alternativas`. | `morfologia.nim`, `sintactico.nim` |
| **Verbo `ir` como verbo principal** (`Nosotros fuimos al hogar.`, `Voy al planeta.`) | `ir` solo es válido como auxiliar de `ir + a + infinitivo`. En uso principal o con preposición direccional se **retiene** con explicación (nunca se inventa `vin`). | `sintactico.nim`, `generador_*.nim` |
| **Palabra desconocida** (`¿Quieren comida?`, `Tu planeta azul.`) | Se registra en `ri.motivosRetencion`; ambos generadores verifican `motivosRetencion.len > 0` al inicio y retornan `ceRetendido` sin salida parcial. | `sintactico.nim`, `generador_*.nim` |
| **Números límite y compuestos** (`9.999`, `treinta y una`, `10000`, `treinta y quince`) | `9.999` colapsa el separador de miles → `9999` (`ti-ti-mok-ti-mok-sel` / `hev-hev-hev-hev`); `treinta y una` = `31` válido (`enValido`); `10000` y `treinta y quince` se marcan `enNoConvertido` y se retienen. | `normalizador.nim`, `numeros*.nim` |
| **Corrección de una sola lengua** (`teka` en semana 2) | Tras `cargar senales_semana2.txt`, `teka` significa `territorio reclamado` en Kethari y `mak` sigue siendo `tierra` en Ozh. Traducir «Queremos tierra.» valida Ozh (`lom mar ʔenka mak`) y retiene Kethari (no arriesga usar `teka`). | `cargar_conocimiento.nim`, `base_datos.nim` |
| **Traducción malformada** (simulación de fallo interno) | Los validadores *Round-Trip* bloquean `¿?` en Kethari, falta de `-esh` con número > 1, falta de `ka`, falta de `zi`/`mar`/`tho` en Ozh, omisión de `ʔa-` o plurales en Ozh, dejando la traducción en estado `'invalida'`. | `validador_kethari.nim`, `validador_ozh.nim` |

---

## 6. Verificación y Cobertura de Pruebas Automáticas

El proyecto cuenta con pruebas unitarias por módulo y dos suites principales de extremo a extremo:
- **`axios/tests/integracion/casos_esperados.nim`:** **38 pares bilingües completos** (español → Kethari + Ozh + validación *Round-Trip*), cubriendo todas las señales de semana 1 y 2, los 6 tipos de pregunta, afirmaciones cortas, negación, posesivos (`mi`, `tu`, `su`, `nuestro`), plurales `-s`/`-es`/`-ces`, futuro simple y perifrástico `ir a`, pretérito imperfecto, cantidades hasta `9.999`, typos, falta de tildes/ñ/signos y multipalabra (`seres vivos`).
- **`axios/tests/integracion/prueba_integracion.nim`:** ejecuta la regresión de análisis de entrada + los 38 pares bilingües + retenciones (`ir` y desconocidas) + bloqueo *Round-Trip* de 19 frases inválidas + carga dinámica de `senales_semana2.txt` con separación `teka`/`mak` y consulta histórica por fecha.

---

## 7. Declaración de Uso de Herramientas de Inteligencia Artificial

En cumplimiento con la sección 7 del enunciado del proyecto (*Sustentación*), se declara explícitamente que durante el desarrollo se utilizaron **Antigravity y ChatGPT** como herramientas de apoyo técnico para:
- Auditoría del repositorio frente a la rúbrica oficial y detección de bugs lingüísticos/estructurales.
- Asistencia en la refactorización del analizador sintáctico descendente recursivo, validadores *Round-Trip*, cargador dinámico y eliminación de reglas quemadas en código.
- Diseño y verificación de pruebas automáticas y documentación técnica.

**Aclaración técnica obligatoria:** el sistema entregado **no utiliza ningún modelo de lenguaje, API de inteligencia artificial, servicio en red, librería de NLP ni generador de analizadores**. Toda la lógica del compilador-traductor se ejecuta de forma 100 % determinista, local y sin conexión sobre Nim y SQLite.

---

## 8. Revisión final del motor

### 8.1 Conservación de información y políticas configurables

La decisión D023 evita sobrescribir o descartar un clítico cuando no puede representarse junto a un objeto nominal. La decisión D024 separa las sugerencias de Levenshtein de las correcciones autorizadas. La distancia de edición por sí sola no constituye una prueba de equivalencia.

Las políticas revisadas en D025 incluyen `sintaxis.clusividad.*`, `orden`, `poseedor.posicion`, `numero.posicion` y `evidencial.defecto`. Esta última remite a una clave evidencial de Ozh (por defecto, `evidencial.reportado`). Se conserva la agrupación de tiempos y otras decisiones estructurales del motor; no se afirma que toda decisión esté externalizada.

### 8.2 Comparación semántica en la fase 8

`validador_semantico.nim` añade comprobaciones del predicado (concepto, tiempo agrupado y negación), entidades, interrogativos, posesión, cantidades, plural Kethari, clusividad Kethari y evidencialidad Ozh. La integración en `axios.nim` utiliza los tokens reconocidos por los validadores de destino y los contrasta con la RI. Una discrepancia impide la aprobación y conserva el diagnóstico. El trigger `preguntas_completar` permanece activo.

La comparación se limita a los rasgos comprobados: no recupera información perdida antes de la RI, ni garantiza equivalencia semántica general. Ozh no marca el plural nominal como Kethari; los tiempos agrupados, los complementos y las preposiciones pueden perder matices.

### 8.3 Retrotraducción (adicional)

```mermaid
flowchart LR
    A[Entrada Kethari u Ozh] --> B[Validación léxica y sintáctica]
    B --> C[Conceptos y rasgos reconocidos]
    DB[(SQLite versionado)] --> C
    C --> D[Reconstrucción y morfología española]
    DB --> D
    D --> E[Glosas, lecturas y frases posibles]
```

El módulo `retrotraduccion.nim` expone `retroKethari` y `retroOzh`. La orden `retrotraducir` permite seleccionar idioma, versión y base de datos. Con `--traza` se presentan las glosas. Ejemplos de uso:

```powershell
.\build\axios.exe retrotraducir kethari "an dahl thal" --bd BD/pruebas/BaseAxios_evidencial_pruebas.db --traza
.\build\axios.exe retrotraducir ozh "lom mar ʔen naʔ" --bd BD/pruebas/BaseAxios_evidencial_pruebas.db --traza
```

Las frases son orientativas. El módulo puede ofrecer varias conjugaciones o equivalentes, o solamente lecturas estructuradas en construcciones ambiguas (por ejemplo posesión o interrogación). No se garantiza recuperar la oración original literalmente.

### 8.4 Evidencias de regresión

| Suite o control | Objetivo de revisión |
|---|---|
| `tests/integracion/casos_esperados.nim` | 38 pares con comprobaciones semánticas |
| `tests/integracion/prueba_semantica.nim` | 8 pruebas del predicado |
| `tests/integracion/prueba_retrotraduccion.nim` | 76 reconocimientos inversos y 16 comprobaciones específicas |
| `tests/integracion/prueba_integracion.nim` y suites unitarias | Regresión de las funcionalidades anteriores |
| `PRAGMA integrity_check;` | `ok` |
| `PRAGMA foreign_key_check;` | Ninguna fila |

Estos totales son objetivos, no resultados certificados de la versión final. Se deben adjuntar las salidas reales de consola antes de la entrega. Las 76 pruebas de reconocimiento inverso no equivalen a 76 reconstrucciones completas en español.


## 9. Interfaz gráfica y organización final

La aplicación de escritorio se desarrolla en Nim con Win32. El módulo `src/interfaz/ventana_principal.nim` administra la ventana y navegación; `estilos.nim` concentra la configuración visual; `controlador.nim` ejecuta la CLI local (`axios.exe`) mediante `osproc`. Las cinco vistas están en `src/interfaz/vistas/`. La lógica lingüística y la persistencia permanecen en el motor, evitando duplicar algoritmos.

```mermaid
flowchart LR
    U[Usuario] --> GUI[Interfaz Win32]
    GUI --> C[Controlador Nim]
    C --> CLI[axios.exe]
    CLI --> M[Motor y validadores]
    M <--> DB[(SQLite versionado)]
    CLI --> O[Salida Unicode]
    O --> GUI
```

La base de uso normal es `BD/datos/BaseAxios_verificada.db`. Las operaciones de prueba que modifican el conocimiento deben utilizar una copia. La reorganización separa entrada, sintaxis, generación, validación, persistencia y retrotraducción; `nim.cfg` contiene las rutas de búsqueda de módulos. Los SQL se agrupan por función y `BD/inicializar.sql` conserva el orden de carga; debe ejecutarse desde `BD/`.

**Evidencia observada durante la reorganización:** 8/8 pruebas de predicado y 92/92 comprobaciones inversas, consulta del concepto agua en las tres lenguas, traza completa de ocho fases para «¿Quieres agua?», creación de una versión de conocimiento de prueba y comprobación de integridad de la base principal (`ok`, sin violaciones de claves foráneas). Las comprobaciones manuales de las cinco vistas se confirmaron por el equipo durante la revisión. No se certifican resultados de suites cuya salida final no se ha adjuntado.

**Limitaciones:** interfaz específica de Windows, operaciones síncronas, necesidad de conservar los dos ejecutables y la base de datos, y las limitaciones semánticas e históricas ya descritas. El diseño gráfico no reemplaza los validadores ni altera el alcance lingüístico.
