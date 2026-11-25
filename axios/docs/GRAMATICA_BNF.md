# Gramática BNF del motor de traducción

El analizador léxico, normalizador, corrector, analizador numérico y morfología verbal son de Natalia Velez. Esta gramática consume su `ResultadoAnalisis`; no repite léxico ni reglas en el código.

## Convenciones

- Los terminales entre comillas son formas gramaticales del español o marcas de la lengua destino.
- Los conceptos (`<sustantivo>`, `<verbo-concepto>`, etc.) se resuelven con `entradas_lexicas` y `conceptos` de la base de conocimiento.
- Las reglas de orden, tiempo, negación, número, posesión, interrogación y evidencialidad se leen de `reglas`.

## Producciones

```bnf
<oracion>          ::= <afirmacion> | <pregunta> | <frase-posesiva>

<afirmacion>       ::= <sujeto> <verbo> <objeto>
                     | <sujeto> <verbo>
                     | <verbo> <objeto>
                     | <verbo> <sujeto>

<pregunta>         ::= <interrogativo> <sujeto> <verbo> <objeto>
                     | <interrogativo> <sujeto> <verbo>
                     | <sujeto> <verbo> <objeto> "?"
                     | <sujeto> <verbo> "?"
                     | <verbo> <objeto> "?"
                     | <verbo> "?"

<frase-posesiva>   ::= <posesivo> <sustantivo>

<sujeto>           ::= <pronombre> | <sintagma-nominal>
<objeto>           ::= <sintagma-nominal>
<sintagma-nominal> ::= <cantidad> <sustantivo>
                     | <posesivo> <sustantivo>
                     | <sustantivo>

<pronombre>        ::= "yo" | "tú" | "usted" | "él" | "ella"
                     | "nosotros" | "ustedes" | "ellos" | "ellas"
<posesivo>         ::= "mi" | "mis" | "tu" | "tus" | "su" | "sus"
                     | "nuestro" | "nuestra" | "nuestros" | "nuestras"
<interrogativo>    ::= "qué" | "cuándo" | "dónde" | "cuántos" | "quién"
<negacion>         ::= "no"
<auxiliar>         ::= "van" | "vas" | "vamos" | "van a" | "ir a"

<verbo>            ::= <forma-verbal>
                     | <negacion> <forma-verbal>
                     | <perifrasis>

<perifrasis>       ::= <auxiliar> <infinitivo>

<forma-verbal>     ::= forma verbal documentada por la morfología de Natalia
<infinitivo>       ::= infinitivo documentado en el vocabulario
<sustantivo>       ::= forma documentada en el vocabulario, con o sin "s" de plural
<cantidad>         ::= número simple o compuesto documentado por el analizador numérico
```

## Terminales gramaticales

Se reconocen como terminales de la gramática, no como léxico traducible: `¿`, `?`, `.`, `,`, artículos (`el`, `la`, `los`, `las`, `un`, `una`), determinantes negativos (`ninguno`, `ninguna`) y adverbios contextuales (`ayer`, `siempre`). El valor semántico de estos últimos se conserva en la traza de la RI.

La valencia verbal (`querer`, `ver`, `enviar`, `esperar`, `escuchar`, `visitar`, `ser_estar` como transitivos; `venir` como intransitivo) decide si el sintagma que sigue al verbo es objeto o sujeto. Esta decisión se documenta en D018.

## Representación intermedia

```bnf
<ri>               ::= tipo, sujeto, verbo, objeto, cantidad, posesion,
                     interrogativo, evidencial, motivosRetencion, traza
<tipo>             ::= afirmacion | si_no | que | cuando | donde | cuantos | quien
<evidencial>       ::= "zi" | "tho" | "mar"
```

## Realización destino

```bnf
<kethari>          ::= [interrogativo] [sujeto] [objeto] verbo [pregunta.final]
<ozh>              ::= [marcador.tiempo] [negacion] verbo [evidencial] sujeto [objeto] [interrogativo]
```

- Kethari aplica `plural.sufijo` cuando hay cantidad mayor que uno o sustantivo plural, y antepone la cifra en base seis.
- Ozh no marca plural; antepone la cifra en base diez y usa `ʔa-` como prefijo de pregunta sobre el verbo.
- `anir` se usa para `nosotros` en pretérito; `anul` en presente o futuro (D016).
- Si la señal no trae evidencial observado, se usa `mar` y se anota en la traza (D017).
- Si falta un concepto, una forma destino o el sujeto obligatorio, el candidato sale como `retenido` con motivo; nunca se inventa una forma.
