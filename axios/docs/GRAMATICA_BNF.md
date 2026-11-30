# Gramática BNF del analizador sintáctico del español

El analizador sintáctico implementado en `src/sintactico.nim` es un **analizador descendente recursivo** con una función por cada no-terminal principal, alineado 1 a 1 con las producciones de esta gramática. Consume `ResultadoAnalisis` (normalizado, tokenizado y corregido) y consulta todo el léxico, categorías gramaticales y reglas de sintaxis desde SQLite (`entradas_lexicas`, `entradas_categorias`, `reglas`).

## Convenciones

- Los terminales léxicos (`<sustantivo>`, `<pronombre>`, `<interrogativo>`, `<forma-verbal>`, `<infinitivo>`) se resuelven dinámicamente desde SQLite (`entradas_lexicas` y `morfologia.*`).
- Los terminales funcionales (`<determinante>`, `<posesivo>`, `<negacion>`, `<preposicion>`, `<clitico>`, `<adverbio>`, signos y valencia verbal) se leen desde `reglas` (`sintaxis.*`), sin hardcoding en el código fuente.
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

## Correspondencia 1 a 1 con `src/sintactico.nim`

| No-terminal BNF | Procedimiento en `src/sintactico.nim` |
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

- **Tildes y ortografía:** El corrector ortográfico corrige unívocamente errores tipográficos, falta de tildes (`cuando` → `cuándo`) y falta de `ñ` (`ano` → `año`), sin alterar palabras válidas. El parser desambigua contextualmente `tu`/`tú` y `el`/`él` mediante retroceso LL (`<sintagma-nominal>` frente a `<pronombre>`).
- **Plurales y formas compuestas:** `<sustantivo>` aplica las reglas `sintaxis.plural.regla.*` de SQLite (`-ces` → `-z`, `-es`, `-s`) y reconoce expresiones compuestas como `ser vivo` / `seres vivos` o `territorio reclamado` / `territorios reclamados`.
- **Sujeto en preguntas y valencia:** `quién` sin preposición actúa como sujeto interrogativo (`¿Quién envió el mensaje?`); con preposición `a` actúa como objeto interrogativo (`¿A quién escuchan ustedes?`). En construcciones `V S O` (`¿Es él una criatura?`, `¿Ven ustedes las naves?`, `¿Qué quieren ustedes?`), la concordancia verbal y la valencia en `sintaxis.valencia.*` distinguen sujeto y objeto.
- **No invención:** Si aparece una palabra desconocida o el verbo `ir` usado como verbo principal (no auxiliar de perífrasis `ir + a + infinitivo`), la oración se retiene con explicación en `motivosRetencion`.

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
