# Gramática BNF del analizador sintáctico del español

El analizador sintáctico implementado en `src/sintaxis/sintactico.nim` es un **analizador descendente recursivo** con una función por cada no-terminal principal, alineado con las producciones principales de esta gramática y complementado por controles de concordancia, asignación de roles y retención. Consume `ResultadoAnalisis` (normalizado, tokenizado y corregido) y consulta todo el léxico, categorías gramaticales y reglas de sintaxis desde SQLite (`entradas_lexicas`, `entradas_categorias`, `reglas`).

## Convenciones

- Los terminales léxicos (`<sustantivo>`, `<pronombre>`, `<interrogativo>`, `<forma-verbal>`, `<infinitivo>`) se resuelven dinámicamente desde SQLite (`entradas_lexicas` y `morfologia.*`).
- Las categorías y reglas funcionales se consultan en `reglas` (`sintaxis.*`); los signos y el control del reconocimiento forman parte de la lógica del analizador. No se afirma que toda decisión lingüística esté externalizada sin una auditoría del código final.
- Las reglas de realización en Kethari y Ozh (`orden`, tiempo, negación, número, plural, posesión, interrogación, clusividad y evidencialidad) se leen desde `reglas` y `sistemas_numeracion`.

## Producciones BNF

```bnf
<oracion>                    ::= <pregunta>
                               | <afirmacion>
                               | <frase-nominal-aislada>

<pregunta>                   ::= [ "¿" ] <clausula-interrogativa> [ "?" ]
                               | [ "¿" ] <clausula-declarativa> "?"
                               | "¿" <clausula-declarativa> [ "?" ]

<clausula-interrogativa>     ::= <sintagma-interrogativo> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>
                               | <sintagma-interrogativo> <sujeto-preverbal> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>

<afirmacion>                 ::= <clausula-declarativa> [ "." ]

<clausula-declarativa>       ::= <adverbios> <sujeto-preverbal> <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>
                               | <adverbios> <nucleo-verbal> <complementos-postverbales> <adverbios>

<frase-nominal-aislada>      ::= <sintagma-nominal> [ "." ]

<sintagma-interrogativo>     ::= [ <preposicion> ] <interrogativo>

<sujeto-preverbal>           ::= <pronombre>
                               | <sintagma-nominal>

<nucleo-verbal>              ::= [ <negacion-adverbio> ] [ <clitico> ] <forma-verbal-compuesta>

<forma-verbal-compuesta>     ::= <perifrasis>
                               | <forma-verbal>

<perifrasis>                 ::= <auxiliar-ir> <enlace-a> <infinitivo>

<complementos-postverbales>  ::= <adverbios> ( <complemento> <adverbios> )*

<complemento>                ::= [ <preposicion> ] <pronombre>
                               | [ <preposicion> ] <sintagma-nominal>

<sintagma-nominal>           ::= [ <determinante> ] [ <cantidad> ] <sustantivo>
                               | <posesivo> [ <cantidad> ] <sustantivo>
                               | <cantidad> <posesivo> <sustantivo>

<adverbios>                  ::= ( [ "," ] <adverbio> )*
```

## Correspondencia con `src/sintaxis/sintactico.nim`

| No-terminal BNF | Procedimiento en `src/sintaxis/sintactico.nim` |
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
| `<cantidad>` | `parseCantidad` |
| `<posesivo>` | `parsePosesivo` |
| `<pronombre>` | `parsePronombre` |
| `<sustantivo>` | `parseSustantivo` |
| `<adverbios>` | `parseAdverbios` |

## Reglas semánticas y desambiguación

- **Tildes y ortografía:** La revisión D024 admite equivalencias unívocas y reemplazos autorizados por `sintaxis.corrector.auto.*` entre candidatos del corrector. Desde `motor-2` (D033–D034) se admiten además duplicaciones accidentales de un carácter contiguo cuando hay un candidato único, una distancia positiva dentro del límite configurado y ninguna interpretación morfológica de la entrada. Los umbrales y la activación se consultan en SQLite. No se aplica automáticamente cualquier sugerencia de Levenshtein. El parser desambigua contextualmente `tu`/`tú` y `el`/`él` mediante retroceso LL (`<sintagma-nominal>` frente a `<pronombre>`). Las equivalencias ortográficas pueden ser ambiguas en español; se documentan como políticas del dominio.
- **Plurales y formas compuestas:** `<sustantivo>` aplica las reglas `sintaxis.plural.regla.*` de SQLite (`-ces` → `-z`, `-es`, `-s`) y reconoce expresiones compuestas como `ser vivo` / `seres vivos` o `territorio reclamado` / `territorios reclamados`.
- **Sujeto en preguntas y valencia:** `quién` sin preposición actúa como sujeto interrogativo (`¿Quién envió el mensaje?`); con preposición `a` actúa como objeto interrogativo (`¿A quién escuchan ustedes?`). En construcciones `V S O` (`¿Es él una criatura?`, `¿Ven ustedes las naves?`, `¿Qué quieren ustedes?`), la concordancia verbal y la valencia en `sintaxis.valencia.*` distinguen sujeto y objeto.
- **No invención:** Si aparece una palabra desconocida o el verbo `ir` usado como verbo principal (no auxiliar de perífrasis `ir + a + infinitivo`), la oración se retiene con explicación en `motivosRetencion`.

- **Clíticos:** La revisión D023 conserva un clítico como objeto si no hay otro objeto explícito; cuando coexiste con un objeto no pronominal y no puede representarse, se retiene la oración con explicación. No equivale a resolver todos los casos de correferencia.
- **Preposiciones:** La gramática permite reconocerlas; reconocerlas no garantiza conservar su relación semántica. La RI original solo representa sujeto y objeto y el complemento conserva una marca de presencia de preposición durante el análisis. D032 añade una retención específica para complementos interrogativos preposicionales no representables. En «¿En qué planeta están?» se conserva la preposición durante la evaluación del interrogativo, se evita asignar `planeta` como sujeto y se conserva el sujeto tácito de tercera persona plural (`ellos_ellas`). El caso se retiene con diagnóstico y sin salida en ambas lenguas. Esta corrección no implica soporte general para todos los complementos preposicionales.

### Casos de reconocimiento y retención

La BNF describe la estructura de reconocimiento; no todas las estructuras reconocidas son traducibles. El parser puede consumir el grupo nominal asociado a interrogativos de cantidad o de entidad y resolver su función por concordancia y contexto. No se introduce una nueva producción que autorice indiscriminadamente complementos preposicionales.

| Entrada | Resultado verificado con motor-3 |
|---|---|
| ¿Quieres aguua? | Corrige a agua; traducción válida |
| ¿Cuántas naves llegann? | Corrige a llegan; traducción válida |
| ¿Tiene agua? | No reemplaza tiene por viene; sin salida |
| ¿Nos envían mensajes? | Retención por clítico y objeto nominal |
| ¿En qué planeta están? | Retención; sujeto plural conservado |

Los cinco casos se comprueban en `prueba_regresion_motor.nim`.

## Representación intermedia independiente de la lengua

```bnf
<ri>         ::= tipo, sujeto, verbo, objeto, interrogativo, evidencia, motivosRetencion, traza
<entidad>    ::= forma, concepto, persona, numero, categoria, clusividad, cantidad?, posesion?, alternativas
<tipo>       ::= afirmacion | si_no | que | cuando | donde | cuantos | quien
<evidencia>  ::= evNoEspecificada | evObservacionDirecta | evReportado | evInferido
<clusividad> ::= clNoAplica | clInclusivo | clExclusivo
```

## Realización destino desde SQLite

- **Kethari:** lee `orden` (`sujeto,objeto,verbo`), `tiempo.*.sufijo` (`-ok` para pasado/imperfecto/prospectivo, `-ime` para futuro/perifrástico), `negacion.prefijo` (`nu-`), `plural.sufijo` (`-esh` siempre que `numero == ngPlural` o cantidad > 1, tanto en sujeto como en objeto), `poseedor.posicion` (`antes_poseido`), `numero.posicion` (`antes_sustantivo`, base 6), `interrogativo.posicion` (`inicio`), `pregunta.final` (`ka`, sin signos `¿...?`) y `pronombre.nosotros.inclusivo` / `pronombre.nosotros.exclusivo`.
- **Ozh:** lee `orden` (`verbo,evidencial,sujeto,objeto`), `tiempo.*.marcador` (`ʔoka` para pasado/imperfecto/prospectivo, `venu` para futuro/perifrástico), `tiempo.marcador.posicion` (`inicio`), `negacion.palabra` (`ne`) y `negacion.posicion` (`antes_verbo`), `pregunta.prefijo` (`ʔa-`), `interrogativo.posicion` (`final`), `poseedor.posicion` (`despues_poseido`), `numero.posicion` (`antes_sustantivo`, base 10), `plural.sufijo` (`""`) y `evidencial.*` (partícula obligatoria tras el verbo).


## Políticas incorporadas en la revisión final

- La selección de clusividad consulta `sintaxis.clusividad.objeto_segunda`, `sintaxis.clusividad.tiempo.*` y `sintaxis.clusividad.defecto`. Es una hipótesis del proyecto, no una propiedad demostrada para todos los contextos.
- Las reglas de orden, posición del poseedor y posición de la cantidad se consultan en la versión activa; si falta una regla requerida o su valor de posición no es válido, se retiene la salida según D025.
- En Ozh, `evidencial.defecto` indica qué clave de evidencialidad consultar cuando la fuente no está especificada. La política revisada conserva `evidencial.reportado`; no constituye prueba de que el hablante haya recibido un informe.

## Validación posterior e inversión

La fase 8 vuelve a reconocer la salida con los analizadores independientes de Kethari y Ozh. El módulo `validador_semantico.nim` añade comparaciones con la RI: predicado (concepto, tiempo agrupado, negación), entidades, interrogación, cantidades, plural representable, clusividad de Kethari y evidencialidad de Ozh. Estas comparaciones no demuestran equivalencia semántica total ni recuperan información perdida antes de construir la RI.

El módulo `retrotraduccion.nim` reutiliza los analizadores de destino y el conocimiento versionado para recuperar interpretaciones en español. No amplía las producciones del parser español. Desde `motor-3` consulta `sintaxis.retro.*` para la selección de plural, persona nominal, concordancia, cantidad singular y tiempos agrupados, además de las reglas morfológicas existentes. `motor-1` y `motor-2` mantienen los valores de respaldo históricos sin modificar SQLite. La reconstrucción puede ser parcial o múltiple por la ausencia de artículos, la ambigüedad léxica, los tiempos agrupados y otros rasgos no conservados.

## Comprobación de regresión

Desde la raíz de `axios`, usando una copia de pruebas que ya contenga `motor-3`:

```powershell
$bd = "BD/pruebas/BaseAxios_motor3.db"
nim c -r tests/integracion/casos_esperados.nim $bd motor-3
nim c -r tests/integracion/prueba_semantica.nim $bd motor-3
nim c -r tests/integracion/prueba_retrotraduccion.nim $bd motor-3

$bdRegresion = "BD/pruebas/BaseAxios_regresion.db"
sqlite3 $bd ".backup $bdRegresion"
nim c -r tests/integracion/prueba_regresion_motor.nim $bdRegresion
```

Usar un nombre de copia que no exista previamente. Se observaron 8/8 pruebas semánticas con `motor-3`, 92/92 comprobaciones inversas por cada versión (`motor-1`, `motor-2`, `motor-3`) y 8/8 pruebas de regresión. La salida de los 38 pares con `motor-3` debe registrarse explícitamente; la ejecución previa sin argumento de versión evaluó `motor-1`.

La reorganización de módulos y la interfaz gráfica no introducen nuevas producciones BNF: ambas interfaces utilizan el mismo motor. La descripción formal conserva las producciones originales y documenta por separado el control de roles y retenciones añadido; no constituye una auditoría exhaustiva de todas las rutas del parser.
