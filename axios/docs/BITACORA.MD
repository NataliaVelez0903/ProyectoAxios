# Bitácora de decisiones

Las decisiones D001–D022 conservan el registro histórico original. D023–D028 documentan la revisión posterior y prevalecen cuando modifican una política anterior. Los resultados históricos no certifican la regresión de la versión final.

## D001 — Numeración de Kethari

**Fecha:** 2026-11-22
**Responsables:** Natalia Velez Orjuela

### Problema
El manual solo proporciona dígitos de cero a cinco, pero necesitamos representar cantidades mayores.

### Alternativas
1. Interpretar que es decimal y faltan cuatro dígitos.
2. Interpretar que utiliza base seis.

### Decisión
Usar base seis para Kethari.

### Justificación
La señal “ra-sel” representa quince: 2 × 6 + 3 = 15.
La señal “ti-vo” representa seis: 1 × 6 + 0 = 6.

### Prueba
Comprobar que el conversor genera 6 → ti-vo y 15 → ra-sel, y comprobar la conversión inversa.

### Estado y resultado
Decisión documentada. El conversor quedó implementado en `src/generacion/datos_destino.nim`: 6 → `ti-vo` y 15 → `ra-sel`, con conversión inversa en `valorNumero`. `tests/unitarias/prueba_sintaxis.nim` comprueba ambos sentidos y `tests/integracion/prueba_generadores.nim` comprueba `ra-sel` y `ti-vo` en oraciones completas.

## D002 — Tildes y versiones del conocimiento

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Aceptar entradas sin tildes sin perder información del texto original ni cambiar la interpretación de preguntas anteriores.

### Alternativas
1. Eliminar las tildes del texto utilizado para el análisis.
2. Conservarlas y generar una clave adicional para las búsquedas.

### Decisión
Conservar las tildes y la ñ en el texto analizado. Configurar equivalencias sin acentos para las búsquedas y separar los signos sin eliminarlos. Guardar estas reglas en normalizacion-1, conservando inicial-1.

### Justificación
Eliminar las tildes puede confundir formas como envío y envió. Las versiones permiten conservar el conocimiento utilizado anteriormente.

### Prueba y resultado
La consulta de reglas devuelve 32 para inicial-1 y 42 para normalizacion-1. La comprobación de claves foráneas no devuelve errores. Se verificó en Nim la separación de signos y la conservación de tildes. La pregunta 8, procesada con normalizacion-1, almacenó “¿ cuándo vendrán ustedes ?” y conservó el texto original.

### Estado
Implementado y probado.

## D003 — Vocabulario numérico del español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Reconocer números escritos en español, incluyendo tildes, variantes de género y palabras con más de una interpretación.

### Alternativas
1. Escribir el vocabulario numérico directamente en Nim.
2. Almacenar el vocabulario como reglas en SQLite y consultarlo desde Nim.

### Decisión
Crear numeros-1. Clasificar las palabras en cero, unidades, unidades ambiguas, números simples, decenas, centenas, centenas exactas, millares y conectores. Establecer los límites de 0 a 9999.

### Justificación
El almacenamiento en SQLite facilita ampliar el conocimiento sin cambiar el código. La clasificación facilita componer números. Option permite distinguir una palabra desconocida, un cero y un conector sin valor numérico. “un” y “una” pueden ser artículos o números.

### Prueba y resultado
Se verificaron 105 reglas, 104 entradas léxicas y 16 dígitos en numeros-1, sin errores de integridad ni de claves foráneas. prueba_numeros.nim comprueba quince, dieciseis, VEINTIDÓS, cero, un, una, ciento, quinientas, mil, el conector y y el tratamiento de agua como palabra no numérica.

Resultado final: Pruebas de vocabulario numerico: OK.

### Estado
Implementado y probado.

## D004 — Composición de números en español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Interpretar cantidades compuestas como “treinta y dos” y “dos mil quince”, rechazando expresiones incorrectas.

### Alternativas
1. Sumar los valores reconocidos.
2. Aplicar reglas según el grupo numérico de cada palabra.

### Decisión
Implementar funciones en numeros.nim para convertir unidades, decenas, centenas y millares. Consultar los límites en SQLite, mantener la ambigüedad de un y una aislados y rechazar expresiones que no cumplan las reglas.

### Justificación
Sumar valores directamente permitiría expresiones incorrectas como “treinta y quince”. Separar la composición facilita su validación y mantenimiento.

### Prueba y resultado
prueba_composicion.nim comprobó casos válidos: cero → 0, uno → 1, quince → 15, dieciseis → 16, VEINTIDÓS → 22, treinta y dos → 32, noventa y nueve → 99, cien → 100, ciento cinco → 105, doscientos quince → 215, quinientas treinta y dos → 532, mil → 1000, mil cien → 1100, dos mil quince → 2015, dos mil trescientos cuarenta y cinco → 2345 y nueve mil novecientos noventa y nueve → 9999.

También rechazó agua, un, una, ciento, cien cinco, treinta y quince, treinta dos, treinta y, dos mil mil, uno mil, diez mil, mil cero, cero cinco y una entrada vacía.

Resultado final: Pruebas de composicion numerica: OK.

### Estado
Implementado y probado. La integración en oraciones se documenta en D006.

## D005 — Diseño del AFD léxico y posiciones

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Separar oraciones en unidades léxicas y conservar sus posiciones para las siguientes fases y el registro de correcciones.

### Alternativas
1. Utilizar expresiones regulares.
2. Utilizar un generador automático de analizadores léxicos.
3. Construir manualmente un autómata finito determinista.

### Decisión
Implementar un AFD manual en lexico.nim, con cuatro tipos de tokens: palabras, números, signos y elementos desconocidos. Cada token almacena tipo, lexema, inicio y fin. Las posiciones son Unicode, comienzan en cero y el extremo final es exclusivo, sobre el texto normalizado.

### Justificación
El AFD manual permite controlar las transiciones y cumplir los requisitos del proyecto. Unicode permite manejar tildes, ñ y signos de interrogación. Las posiciones facilitan el registro posterior de errores y correcciones.

### Prueba y resultado
prueba_lexico.nim verifica palabras con tildes, dígitos, signos, posiciones, caracteres desconocidos, combinaciones de letras y números y entradas vacías.

| Tipo | Lexema | Inicio | Fin |
|---|---|---:|---:|
| tkSigno | ¿ | 0 | 1 |
| tkPalabra | cuándo | 2 | 8 |
| tkPalabra | llegan | 9 | 15 |
| tkNumero | 15 | 16 | 18 |
| tkSigno | ? | 19 | 20 |

Resultado final: Pruebas del AFD lexico: OK.

### Estado
Implementado y probado.

## D006 — Integración de números en oraciones

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Reconocer cantidades dentro de oraciones completas, conservando las posiciones y las posibles ambigüedades.

### Alternativas
1. Reemplazar directamente las palabras numéricas por su valor.
2. Conservar los tokens y almacenar por separado las interpretaciones numéricas.

### Decisión
Integrar el analizador léxico con el conversor mediante numeros_en_texto.nim. Registrar valor opcional, estado, posiciones e intervalo de tokens. Clasificar en enValido, enAmbiguo y enNoConvertido. Reconocer dígitos y comprobar los límites almacenados en SQLite.

### Justificación
Conservar los tokens evita perder información. Las formas un y una no deben reemplazarse automáticamente porque su interpretación depende del contexto.

### Prueba y resultado
| Entrada | Valor | Posiciones |
|---|---:|---|
| tenemos dos mil quince libros | 2015 | 8–22 |
| llegan treinta y dos personas | 32 | 7–20 |
| necesitamos cien litros | 100 | 12–16 |
| tenemos veintidos libros | 22 | 8–17 |
| llegan 15 personas | 15 | 7–9 |
| tenemos cero errores | 0 | 8–12 |
| nueve mil novecientos noventa y nueve | 9999 | 0–37 |

También se comprobaron cantidades separadas, una como ambigua, treinta y quince y 10000 como no convertidos y oraciones sin números. Se solucionó un error de autoimportación separando el módulo y el archivo de prueba.

Resultado final: Pruebas de numeros en oraciones: OK.

### Estado
Implementado y probado. Los separadores de miles no forman parte del reconocimiento numérico implementado.

## D007 — Distancia de Levenshtein

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Identificar posibles errores de escritura que una comparación exacta no permite reconocer.

### Alternativas
1. Utilizar únicamente coincidencias exactas.
2. Utilizar una librería externa de corrección.
3. Implementar manualmente la distancia de Levenshtein.

### Decisión
Implementar levenshtein.nim mediante programación dinámica y una matriz de costos. Inserción, eliminación y sustitución cuestan uno; los caracteres iguales cuestan cero. Utilizar Unicode.

### Justificación
Permite comparar palabras y controlar el algoritmo sin depender de librerías externas de corrección. Una distancia pequeña indica similitud, no una corrección segura.

### Prueba y resultado
| Palabra A | Palabra B | Distancia |
|---|---|---:|
| agua | agua | 0 |
| aguat | agua | 1 |
| llegn | llegan | 1 |
| caza | casa | 1 |
| agau | agua | 2 |
| paz | agua | 4 |
| camion | camión | 1 |
| ano | año | 1 |
| Cadena vacía | agua | 4 |
| agua | Cadena vacía | 4 |
| Cadena vacía | Cadena vacía | 0 |

También se verificó la simetría. Resultado final: Pruebas de Levenshtein: OK. Commit confirmado: faaf090.

### Estado
Implementado y probado.

## D008 — Corrección ortográfica y manejo de ambigüedades

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Evitar cambios sobre palabras válidas y conservar las alternativas cuando existan empates. Una palabra ausente del vocabulario no necesariamente está mal escrita.

### Alternativas
1. Reemplazar automáticamente por el candidato de menor distancia.
2. Elegir el primer candidato en caso de empate.
3. Conservar las palabras válidas y generar sugerencias manteniendo alternativas.

### Decisión
Implementar corrector.nim y cargarVocabularioEspanol en base_datos.nim. Combinar el vocabulario español de SQLite con las reglas numéricas. Buscar primero coincidencias exactas, luego claves sin tildes y finalmente Levenshtein. Conservar candidatos de distancia mínima.

| Longitud | Distancia máxima |
|---|---:|
| 1 a 3 | 0 |
| 4 a 7 | 1 |
| 8 o más | 2 |

Estados: ecValida, ecEquivalente, ecSugerida, ecAmbigua y ecDesconocida. No sustituir palabras automáticamente.

### Justificación
Palabras como caza y casa pueden ser válidas aunque tengan distancia uno. Envío y envió muestran que eliminar tildes puede producir ambigüedad. Los límites reducen sugerencias poco confiables.

### Prueba y resultado
Se cargaron 99 palabras con numeros-1. Con el vocabulario controlado se obtuvieron:

| Entrada | Estado | Distancia | Candidatos |
|---|---|---:|---|
| agua | ecValida | 0 | agua |
| aguat | ecSugerida | 1 | agua |
| llegn | ecSugerida | 1 | llegan |
| cuando | ecEquivalente | 0 | cuándo |
| envio | ecAmbigua | 0 | envió, envío |
| pato | ecAmbigua | 1 | gato, rato |
| caza | ecValida | 0 | caza |
| xyz | ecDesconocida | -1 | Ninguno |

También se comprobó la conexión con el vocabulario real y la equivalencia numérica sin tilde. Resultado final: Pruebas del corrector: OK. Commit confirmado: 112830e.

### Estado
Implementado y probado. D012 amplía el vocabulario con formas verbales y D013 registra correcciones aceptadas.

## D009 — Morfología verbal regular

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Reconocer conjugaciones de los infinitivos del vocabulario sin perder sus posibles interpretaciones.

### Alternativas
1. Almacenar individualmente todas las conjugaciones.
2. Generar conjugaciones mediante reglas de terminación.
3. Reconocer únicamente infinitivos.

### Decisión
Crear morfologia-1 con 72 reglas (tres grupos ar, er, ir; cuatro tiempos del indicativo; seis combinaciones de persona y número). Implementar morfologia.nim para determinar forma, infinitivo, raíz base, terminación, persona, número y tiempo. Inicialmente generar escuchar, esperar, hablar, llegar y visitar. Contemplar el ajuste llegar → llegué y conservar las ambigüedades.

### Justificación
Las terminaciones almacenadas en SQLite facilitan ampliar el conocimiento sin registrar cada conjugación por separado. Hablamos puede ser presente o pretérito, por lo que no se debe elegir una lectura sin contexto.

### Prueba y resultado
morfologia-1 contiene 177 reglas. La carga inicial se verificó sin errores de integridad ni claves foráneas. La prueba de regresión confirmó 72 reglas, cinco verbos y 125 registros morfológicos. Se verificaron llegas, llegaron, llegaban, llegarán, escuchan, esperaste, visitarán, llegué, llegue y la ambigüedad de hablamos y llego dentro de los tiempos admitidos.

Resultado final: Pruebas de morfologia regular: OK.

### Estado
Implementado y probado.

## D010 — Morfología verbal irregular

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Las reglas regulares no sirven para todas las conjugaciones y pueden producir formas incorrectas como quero o veno.

### Alternativas
1. Aplicar reglas regulares a todos los verbos.
2. Escribir excepciones directamente en Nim.
3. Almacenar las conjugaciones especiales en SQLite.

### Decisión
Crear morfologia-2 con 12 reglas de clasificación y 168 conjugaciones explícitas para enviar, estar, querer, ser, venir, ver e ir. Enviar requiere tratamiento de acentuación; ir se incorpora para las perífrasis. Conservar la raíz base asociada al infinitivo y dejar vacía la terminación de las formas explícitas. Consultar la clasificación desde SQLite.

### Justificación
Se evita generar conjugaciones inexistentes y se facilita ampliar el conocimiento. Se preservan lecturas como fui de ser o de ir.

### Prueba y resultado
La prueba final confirmó 252 reglas morfológicas y 300 registros verbales correspondientes a 12 infinitivos y sus conjugaciones. Se comprobaron quiero, quisieron, querrán, estoy, estuvieron, vengo, vendrán, vendran, soy, somos, veo, vio, voy, van, envío, envió y llegaron. El total esperado de reglas de morfologia-2 es 357.

Resultado final: Pruebas de morfologia irregular: OK.

### Estado
Implementado y probado.

## D011 — Reconocimiento de perífrasis verbales

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El análisis individual no identifica construcciones de varias palabras como van a llegar.

### Alternativas
1. Analizar cada verbo independientemente.
2. Reemplazar los componentes por una única forma verbal.
3. Reconocer la construcción y almacenar su interpretación sin modificar los tokens.

### Decisión
Crear morfologia-3 con cuatro reglas para ir + a + infinitivo. Implementar perifrasis.nim para identificar auxiliar, principal, raíz base, persona, número, tiempo posible y posiciones e intervalo de tokens. Admitir auxiliar en presente e imperfecto y mantener requiereContexto.

### Justificación
La construcción puede expresar una acción futura o una intención en el pasado. Conservar los tokens e interpretaciones permite que la siguiente fase evalúe su contexto.

### Prueba y resultado
Se comprobaron voy a llegar, vas a hablar, va a enviar, vamos a escuchar, van a venir, van a llegar e iban a llegar, así como posiciones, construcciones incompletas y múltiples perífrasis. El total esperado de morfologia-3 es 361 reglas.

Resultado final: Pruebas de perifrasis verbales: OK.

### Estado
Implementado y probado.

## D012 — Integración del análisis de palabras

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Los módulos funcionaban por separado y el corrector no reconocía todas las conjugaciones válidas admitidas.

### Alternativas
1. Incorporar toda la lógica directamente en axios.nim.
2. Crear un módulo independiente que coordine las fases.

### Decisión
Crear analisis_palabras.nim y la función analizarTexto. Incorporar al vocabulario del corrector las conjugaciones y el enlace de las perífrasis. ResultadoAnalisis reúne texto original, normalizado, tokens, cantidades, evaluaciones ortográficas, interpretaciones verbales y perífrasis. No aplicar sugerencias ni resolver ambigüedades automáticamente.

### Justificación
Un módulo independiente facilita las pruebas y la entrega al analizador sintáctico. El vocabulario ampliado protege conjugaciones válidas.

### Prueba y resultado
En “¿Cuándo van a llegar treinta y dos?” se reconocieron nueve tokens, la cantidad 32 y la perífrasis van a llegar. También se conservaron las dos lecturas de hablamos, fui y envio; llegaron fue válida; aguat sugirió agua; llegn obtuvo llega, llegan, llego y llegó; una se reconoció como ambigua y xyz como desconocida. Tenemos quedó desconocida porque tener no está en el vocabulario morfológico. Se verificaron entradas vacías y conservación de los tokens.

Resultado final: Pruebas de integracion: OK.

### Estado
Implementado y probado.

## D013 — Registro de correcciones ortográficas

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Registrar las sugerencias aceptadas sin perder el texto original, sus posiciones ni la trazabilidad.

### Alternativas
1. Aplicar automáticamente las sugerencias.
2. Modificar el texto original de SQLite.
3. Aplicar solo las correcciones aceptadas y registrar los cambios por separado.

### Decisión
Implementar registro_correcciones.nim, aplicarCorrecciones y guardarCorrecciones. Usar las tablas preguntas, correcciones y trazas existentes. Conservar texto original y normalizado, almacenar texto_corregido, validar candidatos y posiciones Unicode y evitar duplicados. Utilizar una transacción para las operaciones de escritura.

### Justificación
Una sugerencia no es necesariamente correcta. El registro separado mantiene la trazabilidad y la transacción evita escrituras parciales.

### Prueba y resultado
prueba_correcciones.nim verifica aplicación, rechazo de candidatos inválidos, protección de palabras válidas, conservación del original y normalizado, posiciones, trazas, duplicados y reanálisis. En una copia temporal se obtuvo:

- Original: año aguat envio
- Corregido: año agua envió
- Correcciones guardadas: 2
- Pregunta ID de la regresión: 11 (copia temporal).

| Original | Reemplazo | Inicio | Fin | Distancia |
|---|---|---:|---:|---:|
| aguat | agua | 4 | 9 | 1 |
| envio | envió | 10 | 15 | 0 |

La distancia cero corresponde a la equivalencia de claves sin tildes, no a la distancia Levenshtein entre las grafías originales. Las posiciones corresponden al texto normalizado previo a la corrección.

Resultado final: Pruebas de registro de correcciones: OK.

### Estado
Implementado y probado.

## D014 — Pruebas finales y entrega del análisis de palabras

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Comprobar que las funcionalidades implementadas siguen funcionando conjuntamente y definir qué información se entrega a Santiago sin asumir sus responsabilidades.

### Alternativas
1. Entregar los módulos sin ejecutar nuevamente las pruebas.
2. Ejecutar las pruebas de regresión y documentar la interfaz de entrega.
3. Incorporar las funcionalidades de los demás integrantes en el módulo de análisis de palabras.

### Decisión
Ejecutar las 13 pruebas en una copia temporal de SQLite, verificar la integridad y las versiones del conocimiento, y documentar la entrega mediante analisis_palabras.nim y registro_correcciones.nim. Entregar ResultadoAnalisis y ResultadoCorrecciones; cuando se acepte una corrección, analizar de nuevo el texto corregido para actualizar los tokens y las interpretaciones.

### Justificación
Las pruebas de regresión permiten detectar fallos en módulos anteriores. Una interfaz documentada facilita la integración sin duplicar el trabajo de Santiago. Las ambigüedades se conservan para que puedan evaluarse en las siguientes fases.

### Pruebas y resultados
| Archivo | Resultado observado |
|---|---|
| prueba_bd.nim | OK |
| prueba_registro.nim | OK |
| prueba_numeros.nim | OK |
| prueba_composicion.nim | OK |
| prueba_lexico.nim | OK |
| prueba_numeros_texto.nim | OK |
| prueba_levenshtein.nim | OK |
| prueba_corrector.nim | OK |
| prueba_morfologia.nim | OK |
| prueba_morfologia_irregular.nim | OK |
| prueba_perifrasis.nim | OK |
| prueba_integracion.nim | OK |
| prueba_correcciones.nim | OK |

Resultado registrado: **13 de 13 pruebas finalizaron con código de salida exitoso; ninguna falló.** Las dos primeras pruebas son interactivas y en la ejecución registrada recibieron entradas vacías. Se solicitó repetirlas con una palabra y una pregunta no vacías. La responsable confirmó posteriormente haber terminado las comprobaciones complementarias (repetición interactiva, integridad, claves foráneas, versiones y revisión de Git); no se adjuntaron sus salidas al registro disponible.

Los conteos previstos son 32, 42, 105, 177, 357 y 361 reglas para las seis versiones, respectivamente. Las pruebas no modificaron la base principal, pues se ejecutaron sobre una copia temporal.

### Entrega
- Texto original y normalizado; texto corregido cuando corresponda.
- Tokens, tipos y posiciones Unicode.
- Cantidades y estados numéricos.
- Evaluaciones, candidatos y correcciones aceptadas.
- Interpretaciones morfológicas, perífrasis y ambigüedades.
- Scripts SQL, módulos Nim, pruebas, README y bitácora.

El análisis sintáctico, la gramática BNF, la representación intermedia y la generación y validación de traducciones no forman parte de esta implementación.

### Estado y resultado
Implementación y regresión final completadas dentro del alcance definido. Documentación preparada para la entrega. Pendiente realizar y confirmar la entrega formal a Santiago y guardar los cambios finales de documentación en Git.

## D015 — Organización de archivos y regresión con las nuevas rutas

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El código fuente, los archivos de prueba y los ejecutables se encontraban mezclados. También había bases antiguas, archivos vacíos y una carpeta src externa duplicada, lo que dificultaba identificar los archivos vigentes y preparar la entrega.

### Alternativas
1. Conservar la estructura existente.
2. Separar los archivos por responsabilidad y conservar las bases anteriores como respaldos.
3. Eliminar los archivos generados y las bases antiguas sin revisar su contenido ni su uso.

### Decisión
Mantener los módulos en src, mover los 13 archivos prueba_*.nim a tests mediante git mv, separar los ejecutables en build y conservar las bases anteriores en respaldos. Mantener los scripts SQL y la base de trabajo BaseAxios_verificada.db en BD. Actualizar .gitignore y configurar nim.cfg con las rutas src y build. Retirar los archivos vacíos y el ejecutable externo antiguo mediante los comandos correspondientes de Git cuando estaban versionados. Actualizar la documentación con las nuevas rutas.

### Justificación
La separación facilita la lectura, compilación y mantenimiento del proyecto. Conservar los respaldos evita perder información de las versiones anteriores. Mantener los scripts SQL en su ubicación evita alterar las referencias de inicializar.sql. No se requiere modificar los algoritmos de análisis ni ampliar el alcance de Natalia.

### Pruebas y resultados
- Git registró el movimiento de los 13 archivos de prueba a tests.
- Se comprobó que la base de trabajo quedó en BD y las dos bases anteriores en respaldos.
- Se comprobó que cuatro archivos antiguos estaban vacíos y se retiraron junto con el ejecutable externo antiguo. La carpeta src externa dejó de existir; no se retiró axios/src.
- La prueba de integración reportó: Pruebas de integracion: OK.
- La regresión con las nuevas rutas reportó: Pruebas exitosas: 13 de 13.

La regresión utilizó el procedimiento de copia temporal de SQLite y contempló entradas no vacías para las dos pruebas interactivas. El resumen de consola confirma los códigos de salida exitosos; no se adjuntó el detalle de cada salida de esta segunda regresión.

### Estado
Reorganización y regresión completadas. Documentación actualizada. Pendiente verificar el commit y su publicación en develop, así como la entrega formal a Santiago.

## D016 — `anir` y `anul` en Kethari (clusividad morfológica y reglas en BD)

**Fecha:** 2026-11-25 (actualizada 2026-11-29)
**Responsables:** Santiago Bonilla, Natalia Velez Orjuela

### Problema
El manual 0.7 (sección 3.1 y nota 3.5) registra dos formas para `nosotros` en Kethari (`anul` y `anir`) e indica que el equipo de lingüística no cree que sean sinónimos, sin resolver explícitamente la regla de selección.

### Alternativas
1. Usar siempre `anul` e ignorar `anir`.
2. Analizar la morfología pronominal y las señales reales para distinguir **clusividad** (`nosotros inclusivo` vs `nosotros exclusivo`), parametrizando ambas formas en SQLite.
3. Retener toda oración con `nosotros` hasta recibir una nueva versión del manual.

### Decisión
Modelar la **clusividad semántica** (`Clusividad`: `clInclusivo` / `clExclusivo`) en la Representación Intermedia y almacenar el mapeo Kethari en SQLite (`motor_v1.sql`) mediante `pronombre.nosotros.inclusivo = anul` y `pronombre.nosotros.exclusivo = anir`, eliminando cualquier literal Kethari del código Nim:
- Se selecciona `clExclusivo` (`anir`) cuando el objeto involucra a la 2.ª persona (`tú`/`ustedes`, pues el oyente queda necesariamente excluido de «nosotros») o en narraciones en pasado (`tgPreterito`, `tgImperfecto`, `tgProspectivoPasado`) donde el emisor relata una acción propia de su grupo.
- Se selecciona `clInclusivo` (`anul`) en declaraciones compartidas o prospectivas en presente/futuro sin objeto en 2.ª persona.

### Justificación
La evidencia morfológica y las señales reales del expediente respaldan esta distinción:
- Morfología pronominal del manual 3.1: `an` (yo) + `ul` (tú) = **`anul`** (*nosotros inclusivo*, yo + tú/ustedes), frente a `an` (yo) + `ir` (él/ella) = **`anir`** (*nosotros exclusivo*, yo + él/ellos, excluyendo al oyente).
- Evidencia directa en las señales registradas:
  - **Día 1 (Kethari):** `anir ombraesh salok` (*«Nosotros enviamos mensajes.»*) — pasado, acción exclusiva del emisor.
  - **Día 2 (Kethari):** `anul parn thal` (*«Nosotros queremos paz.»*) — presente inclusivo.
  - **Día 4 (Kethari):** `anir ulesh nukorok` (*«Nosotros no los vimos a ustedes.»*) — prueba decisiva de exclusividad: el objeto es `ulesh` (*ustedes*), por lo que el sujeto *nosotros* no puede incluir al oyente.
  - **Día 7 (Kethari):** `anul ti-vo lunesh tepime` (*«Nosotros esperaremos seis ciclos.»*) — futuro inclusivo.
  - **Día 10 (Semana 2, Kethari):** `anir mok-ra sorinesh korok` (*«Nosotros vimos veintiséis estrellas.»*) — pasado exclusivo.

### Prueba y resultado
En `tests/integracion/casos_esperados.nim` (casos 3, 5, 8, 15 y 19) se verifica: `Nosotros queremos paz.` → `anul parn thal`, `Nosotros esperaremos seis ciclos.` → `anul ti-vo lunesh tepime`, `Nosotros no los vimos a ustedes.` → `anir ulesh nukorok`, `Ayer enviamos mensajes.` → `anir ombraesh salok` y `Nosotros vimos veintiséis estrellas.` → `anir mok-ra sorinesh korok`, dejando la traza `D016` desde SQLite.

### Estado
Implementado, depurado sin hardcoding y probado.

## D017 — Evidencialidad en Ozh y nota 3.5 sobre preguntas

**Fecha:** 2026-11-25 (actualizada 2026-11-29)
**Responsables:** Santiago Bonilla

### Problema
Ozh exige obligatoriamente una partícula evidencial inmediatamente después del verbo (`zi` = observación directa, `mar` = reportado, `tho` = inferido). Sin embargo: (a) las preguntas en español casi nunca explicitan la fuente de conocimiento, y (b) la nota 3.5 del manual advierte que en las preguntas de Ozh la partícula que sigue al verbo no parece referirse a quien pregunta.

### Alternativas
1. Rechazar toda oración que no especifique explícitamente la fuente evidencial.
2. Omitir la partícula en preguntas (violando la regla del manual de que ninguna oración aparece sin partícula).
3. Usar un tipo semántico neutro (`EvidenciaSemantica`) en la RI y aplicar la hipótesis de **cambio de perspectiva evidencial en preguntas**, con `mar` como valor por defecto seguro cuando el hablante no especifica fuente, registrando la decisión en la traza.

### Decisión
La RI utiliza el enum independiente de lengua `EvidenciaSemantica` (`evNoEspecificada`, `evObservacionDirecta`, `evReportado`, `evInferido`), que `src/generacion/generador_ozh.nim` traduce leyendo `evidencial.directo` / `reportado` / `inferido` desde SQLite. Cuando la entrada llega sin fuente explícita (`evNoEspecificada`), se emplea el valor reportado (`mar`, documentado en `reglas`) y se anota `D017` en la traza; la CLI permite además indicar `--evidencia directo|reportado|inferido`.

### Justificación (incluyendo nota 3.5 del manual)
En lenguas con evidencialidad gramaticalizada —fenómeno conocido en lingüística como *interrogative flip* o desplazamiento del anclaje evidencial— la partícula en preguntas no indica cómo sabe el hecho quien pregunta, sino la fuente de conocimiento que se **asume posee el destinatario** para responder. Esto coincide con las señales interrogativas de Ozh del expediente:
- **Día 5 (Ozh):** `ʔasur mar shavi wem` (*«¿Cuándo vienen ustedes? [mar]»*) — pregunta por información comunicada/reportada por los destinatarios.
- **Día 9 (Semana 2, Ozh):** `ʔanem tho shavi wis` (*«¿A quién escuchan ustedes? [tho]»*) — pregunta por una inferencia/identificación del oyente.

Usar `mar` por defecto cuando el español no especifica fuente es diplomáticamente el valor más prudente (no afirma observación directa inexistente ni suposición especulativa), cumple siempre la restricción de partícula obligatoria validada por `validador_ozh.nim` y deja trazabilidad explícita `D017`.

### Prueba y resultado
En `tests/integracion/casos_esperados.nim` se prueban explícitamente los tres valores (`zi` en casos 5, 8, 9, 10, 21; `tho` en casos 4, 7, 18, 20; `mar` explícito en 12, 14, 16) y el valor por defecto `mar` con verificación de traza `D017` en casos sin evidencia explícita (ej. caso 1 `lom mar ʔen naʔ` y caso 11 `venu ʔasur mar shavi wem`).

### Estado
Implementado y probado.

## D018 — Contrato de Representación Intermedia neutra

**Fecha:** 2026-11-25 (actualizada 2026-11-29)
**Responsables:** Santiago Bonilla

### Problema
Desacoplar el análisis del español de la generación de Kethari y Ozh, evitando que los atributos de cantidad o posesión de la oración entera se mezclen entre sujeto y objeto (ej. «Quince naves envían mensajes» o «Tu nave visita nuestro planeta»).

### Alternativas
1. Mantener `cantidad` y `posesion` como campos globales únicos en la RI y adivinar en los generadores a qué entidad pertenecen.
2. Asociar `cantidad`, `posesion` y `clusividad` dentro de cada nodo `Entidad` (`sujeto` y `objeto`), con `EvidenciaSemantica` neutra y serialización `serializarRI`.

### Decisión
Adoptar la estructura de árbol por entidad en `src/sintaxis/representacion_intermedia.nim`: cada `Entidad` almacena `forma`, `concepto`, `persona`, `numero`, `categoria`, `clusividad`, `cantidad: Option[CantidadRI]` y `posesion: Option[PosesionRI]`. Ningún literal de Kethari ni de Ozh aparece en la RI.

### Justificación
Resuelve definitivamente las oraciones con modificadores independientes en sujeto y objeto (como «Quince naves envían mensajes» → `ra-sel kumesh ombraesh sal` / `dra mar ois-ulo gor vesh`, y «Tu nave visita nuestro planeta» → `ul kum anul vael dun` / `kesh mar gor sha thüm ʔenka`) y permite persistir `preguntas.representacion_intermedia` en SQLite.

### Prueba y resultado
Verificado en `tests/unitarias/prueba_sintaxis.nim` (caso 6) y `tests/integracion/casos_esperados.nim` (casos 30 y 31).

### Estado
Implementado y probado.

## D019 — Parser descendente recursivo fiel a BNF y traslado total de reglas a SQLite (`motor-1`)

**Fecha:** 2026-11-29
**Responsables:** Equipo Axios

### Problema
La primera versión de `sintactico.nim` operaba como un bucle lineal sobre tokens con listas quemadas de partículas, posesivos, valencias verbales y ajuste `-gar` en código Nim, incumpliendo el requisito de analizador descendente recursivo fiel a BNF y cero hardcoding.

### Alternativas
1. Mantener el escáner lineal parcheando casos particulares en código.
2. Reescribir `src/sintaxis/sintactico.nim` como un analizador descendente recursivo con retroceso LL y una función por cada no-terminal de `docs/GRAMATICA_BNF.md`, trasladando toda la configuración lingüística a la versión `motor-1` en SQLite (`BD/reglas/motor_v1.sql`).

### Decisión
Implementar el analizador descendente recursivo 1 a 1 con la BNF (`parseOracion`, `parsePregunta`, `parseAfirmacion`, `parseFraseNominalAislada`, `parseClausulaInterrogativa`, `parseClausulaDeclarativa`, `parseSintagmaInterrogativo`, `parseSujetoPreverbal`, `parseNucleoVerbal`, `parsePerifrasis`, `parseFormaVerbal`, `parseComplementosPostverbales`, `parseSintagmaNominal`, `parseCantidad`, `parsePosesivo`, `parsePronombre`, `parseSustantivo`, `parseAdverbios`), conectar el corrector ortográfico (`analizarYCorregir`), soportar miles con punto (`9.999`), tolerancia a falta de `ñ` (`ano` → `año`), plurales `-s`/`-es`/`-ces`, entradas multipalabra (`ser vivo`, `territorio reclamado`) y almacenar todas las reglas en `BD/reglas/motor_v1.sql`.

### Justificación
Garantiza fidelidad formal con la BNF, soporta preguntas con sujeto posverbal (`¿Es él una criatura?`, `¿Qué quieren ustedes?`), `quién` como sujeto vs `a quién` como objeto, desambiguación temporal con `ayer`/`antes` y tolerancia a textos sin tildes ni signos, sin ningún léxico ni regla quemada en el código fuente.

### Prueba y resultado
`tests/unitarias/prueba_sintaxis.nim` (8/8 OK) y `tests/integracion/casos_esperados.nim` (38/38 pares bilingües OK) validan todas las producciones BNF.

### Estado
Implementado y probado.

## D020 — Política de no invención: retención del verbo `ir` y palabras desconocidas

**Fecha:** 2026-11-29
**Responsables:** Equipo Axios

### Problema
El verbo `ir` existe en `morfologia_v2.sql` únicamente como auxiliar de la perífrasis futura `ir + a + infinitivo` («van a llegar»), pero **no tiene traducción en el manual 0.7** (que solo documenta `venir, llegar` → `vin` / `sur`). Formas como `fui`/`fuimos` son además ambiguas entre `ser` e `ir`.

### Alternativas
1. Mapear `ir` a `vin` (`venir`/`llegar`) para producir siempre una traducción.
2. Permitir `ir` exclusivamente como auxiliar de perífrasis (`parsePerifrasis`), resolver `fui`/`fuimos` a `ser` cuando no hay preposición direccional, y **retener con explicación** cualquier uso principal de `ir` (ej. «Nosotros fuimos al hogar», «Voy al planeta») y cualquier palabra desconocida sin respaldo en BD.

### Decisión
Adoptar la alternativa 2. `conceptoDeInfinitivo` consulta exclusivamente `entradas_lexicas` en SQLite; si `ir` aparece como verbo principal o en forma ambigua seguida de preposición direccional (`a`, `al`, `hacia`), se registra el motivo en `ri.motivosRetencion` y tanto `generarKethari` como `generarOzh` retornan `ceRetendido` sin texto.

### Justificación
Cumple estrictamente la Condición #3 de Axios (*«No se inventa nada. Cada palabra transmitida debe estar respaldada por el manual o por una señal registrada.»*), evitando transmitir `vin` (*venir*) cuando el emisor dijo *ir*.

### Prueba y resultado
Verificado en `tests/unitarias/prueba_sintaxis.nim` (caso 2) y `tests/integracion/prueba_integracion.nim` (`probarRetencionesYValidadores`), comprobando que `Nosotros fuimos al hogar.`, `Voy al planeta.`, `¿Quieren comida?`, `Tu planeta azul.` y `xyz` se retienen en ambas lenguas sin generar texto.

### Estado
Implementado y probado.

## D021 — Validadores independientes *Round-Trip* para Kethari y Ozh

**Fecha:** 2026-11-29
**Responsables:** Equipo Axios

### Problema
La Condición #2 de Axios exige que ninguna traducción salga sin ser releída y reconocida como válida por un analizador léxico y sintáctico independiente de Kethari y de Ozh.

### Alternativas
1. Confiar en la salida de los generadores sin relectura.
2. Construir desde cero un AFD léxico y un analizador sintáctico descendente recursivo independientes para Kethari (`src/validacion/validador_kethari.nim`) y para Ozh (`src/validacion/validador_ozh.nim`), alimentados desde SQLite, que bloqueen cualquier frase inválida antes de aprobarla.

### Decisión
Implementar ambos validadores independientes como Fase 8 obligatoria del pipeline en `src/axios.nim`. Solo cuando un candidato supera su validador se marca `estado = 'valida'` con `validada_en` en la tabla `traducciones`; si falla, se bloquea y se guarda `estado = 'invalida'` con el diagnóstico exacto. El trigger SQLite `preguntas_completar` impide marcar una pregunta como `'completada'` si no existen ambas traducciones validadas.

### Justificación
Proporciona defensa en profundidad real: detecta y bloquea signos españoles (`¿?`), omisión de `-esh` con números > 1 en Kethari, omisión de `ka`, orden no SOV/VSO, ausencia o mala posición de `zi`/`mar`/`tho` en Ozh, omisión del prefijo `ʔa-`, plurales prohibidos en Ozh, dígitos de base incorrecta y palabras inventadas.

### Prueba y resultado
`tests/integracion/prueba_integracion.nim` comprueba que ambos validadores aprueban los 38 pares válidos y rechazan 19 frases deliberadamente inválidas (9 Kethari y 10 Ozh).

### Estado
Implementado y probado.

## D022 — Carga dinámica de señales, separación de conceptos (`teka` vs `mak`) e histórico por fecha

**Fecha:** 2026-11-29
**Responsables:** Equipo Axios

### Problema
En la semana 2 llega `senales_semana2.txt` con 6 nuevas señales y la línea `CORRECCION|kethari|teka|tierra|territorio reclamado`. En el manual 0.7, `teka` (Kethari) y `mak` (Ozh) compartían el concepto `tierra`. Actualizar `tierra` in-place corrompería Ozh (`mak` sigue significando *tierra*) y destruiría el historial de qué significaba `teka` antes de la corrección.

### Alternativas
1. Modificar directamente `entradas_lexicas` sobre la versión actual.
2. Crear una nueva fila en `versiones_conocimiento` con marca temporal `creada_en` y `version_padre_id`, clonar el snapshot previo, crear un concepto separado `territorio_reclamado` únicamente para la lengua corregida (`kethari: teka` + `es: territorio reclamado`), registrar la auditoría en `correcciones_lexicas` y exponer consultas históricas mediante `vista_lexico_historico` y `palabra <término> en <fecha>`.

### Decisión
Adoptar la alternativa 2 en `BD/esquema/schema.sql`, `BD/cargas/finalizar_bd.sql`, `src/persistencia/cargar_conocimiento.nim` y `src/persistencia/base_datos.nim`, accesible mediante `axios cargar <archivo>` y `axios palabra <término> [en <fecha>]`.

### Justificación
Preserva intactas todas las versiones anteriores y sus timestamps, evita contaminar `mak` en Ozh, impide que tras la semana 2 Kethari traduzca «tierra» usando `teka` (la retiene por seguridad, acorde a la nota 3.5 sobre `teka` vs `vael`), permite traducir «Ellos no quieren territorios reclamados.» → `iresh tekaesh nuthal` sin recompilar y responde qué significaba `teka` en cualquier fecha anterior o posterior.

### Prueba y resultado
Comprobado en consola con `axios cargar datos/senales_semana2.txt`, `axios palabra teka`, `axios palabra teka en 2026-11-29`, `axios palabra mak` y automáticamente en `tests/integracion/prueba_integracion.nim` (`probarCargaDinamicaEHistorico`).

### Estado
Implementado y probado.

## D023 — Retención de clíticos no representables

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
Un clítico y un objeto nominal podían competir por el único campo objeto de la RI.

### Decisión
Conservar el clítico si no hay objeto; retener cuando existe un objeto nominal y no se puede expresar ambos. No extender arbitrariamente la gramática destino.

### Justificación
Evita perder un participante de la acción.

### Prueba y resultado
`¿Nos envían mensajes?` se retuvo y `¿Envían mensajes?` se tradujo en la base de pruebas `motor-1`.

### Archivos relacionados
`src/sintaxis/sintactico.nim`, `parseOracion`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## D024 — Corrección automática conservadora

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
La menor distancia de edición podía transformar `tiene` en `viene`.

### Decisión
Aplicar equivalencias únicas y sugerencias autorizadas expresamente mediante `sintaxis.corrector.auto.*`; conservar el resto como sugerencias.

### Justificación
La similitud ortográfica no garantiza equivalencia semántica. La autorización es una política del vocabulario del proyecto, no una regla universal (por ejemplo, `ano` también existe en español).

### Prueba y resultado
En las pruebas de consola, `tiene` permaneció sin reemplazar, `aguat` se corrigió a `agua` y `agua` se conservó.

### Archivos relacionados
`src/entrada/registro_correcciones.nim`, `BD/reglas/motor_v1.sql`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## D025 — Políticas de generación consultadas en SQLite

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
Persistían decisiones y valores alternativos en el código de generación.

### Decisión
Consultar las reglas de clusividad, orden, posición del poseedor y cantidad, y evidencialidad predeterminada; retener cuando falta una regla requerida en los casos modificados.

### Justificación
Separa la política lingüística de la lógica del motor. La clusividad inferida es una convención del proyecto, no una propiedad general del español.

### Prueba y resultado
Se verificó la retención de Kethari al eliminar `orden` de una copia y la existencia de `evidencial.defecto` en SQLite. La compilación con esta regla fue exitosa.

### Archivos relacionados
`BD/reglas/motor_v1.sql`, `src/sintaxis/sintactico.nim`, `src/generacion/generador_kethari.nim`, `src/generacion/generador_ozh.nim`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## D026 — Validación semántica posterior a la generación

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
Una frase gramaticalmente válida puede alterar el verbo, la negación o un participante.

### Decisión
Comparar los tokens de salida con la RI en la fase 8, después de la validación léxica y sintáctica; bloquear discrepancias sin desactivar las restricciones SQLite.

### Justificación
Refuerza el control de la salida. No demuestra equivalencia universal ni detecta toda pérdida previa a la RI.

### Prueba y resultado
Suites previstas: `casos_esperados.nim` (38 pares) y `prueba_semantica.nim` (8 casos). La salida final de las suites debe archivarse como evidencia.

### Archivos relacionados
`src/validacion/validador_semantico.nim`, `src/axios.nim`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## D027 — Retrotraducción como funcionalidad adicional

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
Se requiere una operación inversa desde Kethari u Ozh.

### Decisión
Reutilizar los validadores, el vocabulario versionado y la morfología española; devolver glosas, interpretaciones y frases posibles cuando se puedan reconstruir.

### Justificación
La traducción no siempre es reversible de forma unívoca; deben mantenerse las alternativas y advertencias.

### Prueba y resultado
Se observó la salida `15 naves vinieron.` del módulo independiente. El objetivo de `prueba_retrotraduccion.nim` es 92 comprobaciones (76 de reconocimiento y 16 específicas); conservar el resultado real de consola.

### Archivos relacionados
`src/retrotraduccion/retrotraduccion.nim`, `src/axios.nim`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## D028 — Regresión final y conservación de la base

**Fecha de documentación:** 2026-12-03
**Alcance:** Revisión final del proyecto.

### Problema
Las nuevas políticas pueden alterar casos anteriores o depender de la versión activa.

### Decisión
Ejecutar las suites sobre una copia de la base actualizada; verificar integridad y claves foráneas. No borrar el historial ni fabricar resultados o commits.

### Justificación
Permite reproducir las pruebas sin afectar el expediente original.

### Prueba y resultado
Guardar salidas de las suites, `PRAGMA integrity_check;` y `PRAGMA foreign_key_check;`. La confirmación conversacional no sustituye los resultados de consola.

### Archivos relacionados
`tests/`, `BD/`, `README.md`.

### Estado
Cambio documentado según la revisión y las confirmaciones de implementación; conservar las evidencias de ejecución correspondientes.

## Resumen de decisiones

| Código | Decisión | Estado |
|---|---|---|
| D001 | Numeración de Kethari (base 6) | Completado |
| D002 | Tildes y versiones del conocimiento | Completado |
| D003 | Vocabulario numérico del español | Completado |
| D004 | Composición de números en español | Completado |
| D005 | Diseño del AFD léxico y posiciones | Completado |
| D006 | Integración de números en oraciones | Completado |
| D007 | Distancia de Levenshtein | Completado |
| D008 | Corrección ortográfica y manejo de ambigüedades | Completado |
| D009 | Morfología verbal regular | Completado |
| D010 | Morfología verbal irregular | Completado |
| D011 | Reconocimiento de perífrasis verbales | Completado |
| D012 | Integración del análisis de palabras | Completado |
| D013 | Registro de correcciones ortográficas | Completado |
| D014 | Pruebas finales y entrega del análisis de palabras | Completado |
| D015 | Organización de archivos y regresión con las nuevas rutas | Completado |
| D016 | `anir` y `anul` en Kethari (clusividad morfológica en BD) | Completado |
| D017 | Evidencialidad de Ozh y nota 3.5 sobre preguntas | Completado |
| D018 | Contrato de Representación Intermedia neutra por entidad | Completado |
| D019 | Parser descendente recursivo fiel a BNF y cero hardcoding (`motor-1`) | Completado |
| D020 | Política de no invención: retención del verbo `ir` y desconocidas | Completado |
| D021 | Validadores independientes *Round-Trip* para Kethari y Ozh | Completado |
| D022 | Carga dinámica, separación de conceptos (`teka`/`mak`) e histórico por fecha | Completado |
| D023 | Retención de clíticos no representables | Documentado en revisión final |
| D024 | Corrección automática conservadora | Documentado en revisión final |
| D025 | Políticas de generación consultadas en SQLite | Documentado en revisión final |
| D026 | Validación semántica posterior a la generación | Documentado en revisión final |
| D027 | Retrotraducción como funcionalidad adicional | Documentado en revisión final |
| D028 | Regresión final y conservación de la base | Documentado en revisión final |


## D029 — Reorganización de módulos y pruebas

**Fecha de documentación:** 2026-12-04

**Decisión:** agrupar los módulos Nim por responsabilidad, los SQL por función y las pruebas en unitarias, integración y persistencia. Mantener `src/axios.nim` y `BD/inicializar.sql` como puntos de entrada y configurar las rutas de módulos mediante `nim.cfg`.

**Justificación:** facilita mantenimiento y navegación sin duplicar la lógica. Las bases de prueba y los respaldos permanecen fuera del control de versiones cuando no están rastreados previamente.

**Evidencia:** compilación del motor tras reorganizar, 8/8 pruebas semánticas y 92/92 comprobaciones inversas observadas.

## D030 — Interfaz gráfica local

**Fecha de documentación:** 2026-12-04

**Decisión:** construir una aplicación de escritorio en Nim y Win32 que reutiliza la CLI existente mediante un controlador y cinco vistas. Capturar la salida del proceso hasta su finalización, preservar Unicode y separar resultados y traza del traductor.

**Justificación:** no duplicar el procesamiento lingüístico ni introducir un servicio externo. La interfaz admite traducción, retrotraducción, historial, diccionario y carga de conocimiento con confirmación.

**Evidencia:** compilación de la interfaz, traducción con ocho fases completas, retrotraducción Kethari con cuatro alternativas, consulta de agua y creación de una versión de prueba. La interfaz se ejecuta de manera síncrona.

## D031 — Base principal y preparación de entrega

**Fecha de documentación:** 2026-12-04

**Decisión:** conservar la base principal y su historial; usar una copia para ensayos. Configurar `BD/datos/BaseAxios_verificada.db` como ruta gráfica predeterminada.

**Evidencia:** respaldo íntegro, 12 preguntas registradas al momento de la consulta, nueve reglas nuevas presentes y comparación de las reglas de `motor-1` sin faltantes respecto de la base de pruebas; integridad correcta y ninguna violación de claves foráneas. La comparación no acredita identidad completa entre ambas bases. Se mantiene pendiente adjuntar las salidas de la regresión definitiva y verificar los archivos de entrega en Git.
