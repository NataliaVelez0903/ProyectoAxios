# Bitácora de decisiones

Las decisiones D001–D022 conservan el registro histórico original. D023–D036 documentan la revisión posterior y prevalecen cuando modifican una política anterior. Los resultados históricos no certifican la regresión de la versión final.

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

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Un clítico y un objeto nominal podían competir por el único campo `objeto` de la RI.

### Alternativas
1. Omitir el clítico y conservar el objeto nominal.
2. Ampliar la RI y las gramáticas destino para expresar ambos participantes.
3. Retener la oración si no es posible representar ambos sin perder información.

### Decisión
Conservar el clítico cuando no existe otro objeto y retener cuando ambos compiten por el campo `objeto`. Registrar el motivo de retención.

### Justificación
Evita transmitir una oración que omite un participante. No se introducen construcciones destino sin respaldo.

### Prueba y resultado
`¿Nos envían mensajes?` quedó retenida en `motor-1`. En `motor-3`, `prueba_regresion_motor.nim` confirmó que se conserva `nos` en el análisis, el objeto `mensaje` en plural y el motivo de retención; ningún generador emite texto.

### Archivos relacionados
`src/sintaxis/sintactico.nim`, `tests/integracion/prueba_regresion_motor.nim`.

### Estado
Implementado y probado.

## D024 — Corrección automática conservadora

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
La menor distancia de edición podía transformar `tiene` en `viene`, alterando el predicado.

### Alternativas
1. Aceptar siempre el candidato más cercano.
2. Retener toda sugerencia, incluso las equivalencias inequívocas.
3. Aceptar equivalencias únicas y correcciones explícitamente autorizadas en SQLite.

### Decisión
En `motor-1`, aceptar equivalencias únicas y sugerencias autorizadas por `sintaxis.corrector.auto.*`. No elegir arbitrariamente entre candidatos. La ampliación para duplicaciones se registra en D033.

### Justificación
La distancia ortográfica no garantiza equivalencia semántica. Las autorizaciones son convenciones del vocabulario controlado; `ano`, por ejemplo, también es una palabra del español.

### Prueba y resultado
Las trazas de `motor-1` y `motor-2` muestran que `¿Tiene agua?` no se sustituye por `¿Viene agua?`; el motor devuelve error y no emite una traducción válida. La regresión de `motor-3` confirma esta protección. El caso documentado `aguat` → `agua` se conserva en la batería de 38 pares.

### Archivos relacionados
`src/entrada/registro_correcciones.nim`, `BD/reglas/motor_v1.sql`.

### Estado
Implementado y probado; ampliado en D033.

## D025 — Políticas de generación consultadas en SQLite

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Persistían decisiones lingüísticas y valores alternativos en el código de generación.

### Alternativas
1. Mantener valores fijos en los generadores.
2. Consultar las reglas versionadas y retener si falta una regla requerida.

### Decisión
Consultar las reglas de clusividad, orden, posición del poseedor y de la cantidad y evidencialidad predeterminada. Retener en los casos modificados cuando falte una regla obligatoria.

### Justificación
Separa la política lingüística del algoritmo. La clusividad inferida y la evidencia por defecto son convenciones del proyecto, no propiedades generales del español.

### Prueba y resultado
El registro anterior documenta la retención de Kethari al eliminar `orden` en una copia. Las trazas actuales de `motor-2` verifican la utilización de `evidencial.defecto` y la nota D017. Los 38 pares de `motor-1` continuaron aprobados.

### Archivos relacionados
`BD/reglas/motor_v1.sql`, `src/sintaxis/sintactico.nim`, `src/generacion/generador_kethari.nim`, `src/generacion/generador_ozh.nim`.

### Estado
Implementado y probado en los casos indicados.

## D026 — Validación semántica posterior a la generación

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Una frase gramaticalmente válida puede alterar el verbo, la negación, el tiempo o un participante.

### Alternativas
1. Confiar únicamente en el reconocimiento léxico y sintáctico de la salida.
2. Comparar también la salida reconocida con los atributos de la RI.

### Decisión
Aplicar comprobaciones semánticas después del reconocimiento independiente en la fase 8 y bloquear discrepancias. Mantener las restricciones lingüísticas consultadas en SQLite.

### Justificación
Refuerza el control del predicado, entidades y cantidades, entre otros rasgos verificables. No prueba equivalencia universal ni detecta necesariamente pérdidas previas a la construcción de la RI.

### Prueba y resultado
`prueba_semantica.nim` obtuvo 8/8 con `motor-1` y 8/8 con `motor-3` (ID 9), incluyendo aceptación de la salida correcta y rechazo por alteración de negación, tiempo y verbo en ambos idiomas. `casos_esperados.nim` registró 38/38 pares con la selección predeterminada de `motor-1`.

### Archivos relacionados
`src/validacion/validador_semantico.nim`, `src/axios.nim`, `tests/integracion/prueba_semantica.nim`, `tests/integracion/casos_esperados.nim`.

### Estado
Implementado y probado.

## D027 — Retrotraducción como funcionalidad adicional

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Se requiere una operación inversa de Kethari u Ozh hacia español, incluso cuando el original no pueda recuperarse de manera única.

### Alternativas
1. Devolver únicamente equivalencias léxicas.
2. Forzar una única oración española.
3. Reutilizar los validadores y reconstruir glosas, lecturas y posibles oraciones.

### Decisión
Reutilizar los validadores, el léxico versionado y la morfología española. Conservar interpretaciones alternativas y advertencias cuando falten rasgos o exista ambigüedad.

### Justificación
El original exacto no siempre es recuperable. Ozh no conserva necesariamente el número nominal ni la clusividad, por lo que una reconstrucción es orientativa.

### Prueba y resultado
Se registró, entre las alternativas de `ra-sel kumesh vinok`, `15 naves vinieron.`. Tras la actualización de D035, `prueba_retrotraduccion.nim` obtuvo 92/92 en cada una de `motor-1`, `motor-2` y `motor-3`: 76 reconocimientos y 16 comprobaciones específicas por versión.

### Archivos relacionados
`src/retrotraduccion/retrotraduccion.nim`, `src/axios.nim`, `tests/integracion/prueba_retrotraduccion.nim`.

### Estado
Implementado y probado dentro del alcance de reconstrucción.

## D028 — Regresión final y conservación de la base

**Fecha de documentación:** 2026-12-03 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Los cambios de políticas y versiones pueden afectar casos anteriores; los ensayos no deben alterar el expediente principal.

### Alternativas
1. Ejecutar las pruebas directamente sobre la base principal.
2. Ejecutar sobre copias independientes y verificar integridad y versiones.

### Decisión
Usar copias de SQLite para las pruebas, conservar el historial y registrar resultados reales de consola. Separar las comprobaciones históricas de las realizadas con la versión vigente.

### Justificación
Permite reproducir cambios y rechazos sin contaminar las preguntas originales ni sobrescribir conocimiento anterior.

### Prueba y resultado
Se observaron 38/38 pares en `motor-1`, 92/92 comprobaciones inversas por cada una de las tres versiones del motor y 8/8 semánticas en `motor-3`. La base `BaseAxios_motor3.db` devolvió `integrity_check = ok` y ninguna fila en `foreign_key_check`. La nueva suite de regresión se registra en D036. Falta la regresión integral definitiva desde una reconstrucción limpia.

### Archivos relacionados
`tests/`, `BD/pruebas/`, `BD/datos/`, documentación del proyecto.

### Estado
Comprobaciones parciales aprobadas; cierre integral pendiente.

## D029 — Reorganización de módulos y pruebas

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
El crecimiento del proyecto dificultaba encontrar módulos, migraciones, ejecutables y pruebas.

### Alternativas
1. Mantener todos los archivos en carpetas generales.
2. Organizarlos por responsabilidad y actualizar los puntos de entrada.
3. Duplicar módulos para mantener rutas antiguas.

### Decisión
Agrupar `src/` en entrada, sintaxis, generación, validación, persistencia, retrotraducción e interfaz; separar los SQL por función y las pruebas en unitarias, integración y persistencia. Mantener `src/axios.nim` y `BD/inicializar.sql` como puntos de entrada y configurar las rutas en `nim.cfg`.

### Justificación
Facilita mantenimiento y navegación sin duplicar lógica. Las bases y ejecutables locales no se incorporan indiscriminadamente a Git.

### Prueba y resultado
El motor compiló tras reorganizarse; el registro anterior documenta 8/8 pruebas semánticas y 92/92 comprobaciones inversas. El listado posterior a D036 comprende 19 archivos de prueba, contando la nueva suite.

### Archivos relacionados
`src/`, `BD/`, `tests/`, `nim.cfg`, `.gitignore`.

### Estado
Implementado y compilado; verificación definitiva de entrega pendiente.

## D030 — Interfaz gráfica local

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
El uso exclusivo de la CLI limita el acceso visual a las funciones de Axios.

### Alternativas
1. Mantener únicamente la CLI.
2. Crear una interfaz web con un servicio adicional.
3. Crear una interfaz local en Nim y Win32 que reutilice el motor de consola.

### Decisión
Implementar un controlador y cinco vistas: traducción, retrotraducción, historial, diccionario y carga de conocimiento. Capturar la salida del proceso hasta su finalización, conservar Unicode, separar resultados y trazas y confirmar la carga.

### Justificación
Evita duplicar el procesamiento lingüístico o introducir un servicio externo. La ejecución síncrona simplifica la integración, aunque puede bloquear temporalmente la interfaz durante operaciones largas.

### Prueba y resultado
El registro previo documenta la compilación de la interfaz, la traducción con ocho fases, cuatro alternativas inversas, la consulta de `agua` y una carga sobre una base de prueba. Queda pendiente repetir la verificación visual con `motor-3` y los ejecutables finales.

### Archivos relacionados
`src/interfaz/`, `src/axios.nim`.

### Estado
Implementado; verificación visual final pendiente.

## D031 — Base principal y preparación de entrega

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Es necesario preservar las preguntas y el historial de conocimiento al preparar la distribución y actualizar la interfaz.

### Alternativas
1. Reemplazar la base principal por una de pruebas.
2. Reconstruir la base principal perdiendo sus registros.
3. Conservar la base principal, respaldarla y aplicar migraciones versionadas verificadas.

### Decisión
Usar `BD/datos/BaseAxios_verificada.db` como ruta predeterminada de la interfaz y bases separadas para los ensayos. Incorporar las migraciones nuevas a la inicialización y a la base principal solo después de verificar sus resultados.

### Justificación
Preserva el expediente y permite reconstruir una base reproducible desde los SQL sin publicar datos de prueba.

### Prueba y resultado
El registro previo documenta un respaldo íntegro, 12 preguntas al momento de aquella consulta y nueve reglas nuevas presentes en `motor-1`, sin faltantes en la comparación específica de reglas. Se verificaron `motor-2` y `motor-3` en copias; la comparación no demuestra igualdad completa entre bases. La actualización de la base principal y la inicialización siguen pendientes al 4 de diciembre.

### Archivos relacionados
`BD/datos/BaseAxios_verificada.db`, `BD/inicializar.sql`, `BD/reglas/`, `src/interfaz/`.

### Estado
En proceso; migraciones de entrega y revisión de Git pendientes.

## D032 — Retención de interrogativos preposicionales no representables

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
En `¿En qué planeta están?`, el parser trataba `planeta` como sujeto singular y podía perder el sujeto plural implícito y el complemento locativo.

### Alternativas
1. Aprobar la lectura nominal aunque se pierda información.
2. Ampliar la RI y las gramáticas para representar complementos preposicionales.
3. Reconocer la estructura, conservar la concordancia verbal y retener si el complemento no se puede representar.

### Decisión
Modificar `parseClausulaInterrogativa` para distinguir el grupo interrogado con preposición, no asignar ese sustantivo como sujeto del verbo y registrar la retención del complemento no representable.

### Justificación
Evita una traducción formalmente válida pero semánticamente incorrecta sin introducir reglas de destino no documentadas.

### Prueba y resultado
La traza de `motor-1` reconoció `están` en tercera persona plural y sujeto tácito `ellos_ellas`; ambos idiomas quedaron retenidos sin salida. En `motor-3` la nueva regresión confirma el sujeto plural, la concordancia verbal y el motivo de retención.

### Archivos relacionados
`src/sintaxis/sintactico.nim`, `tests/integracion/prueba_regresion_motor.nim`.

### Estado
Implementado y probado para el caso identificado; no implica cobertura completa de todos los complementos.

## D033 — Corrección general de duplicaciones accidentales

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
La política inicial solo aceptaba determinadas erratas autorizadas; `aguua` y `llegann` no se corregían automáticamente.

### Alternativas
1. Agregar cada errata a una lista de excepciones.
2. Aceptar cualquier candidato único de distancia mínima.
3. Aceptar duplicaciones accidentales con un candidato único y sin interpretación verbal válida de la entrada.

### Decisión
Implementar `esDuplicacionAccidental` y ampliar `seleccionarCorreccionesAutomaticas`. Exigir una sugerencia única, ausencia de una interpretación verbal y que eliminar un carácter repetido reconstruya exactamente el candidato. Mantener equivalencias y autorizaciones existentes.

### Justificación
Generaliza este tipo de error sin transformar palabras como `tiene` en `viene`. Una coincidencia aproximada no basta para autorizar una sustitución. No pretende corregir automáticamente cualquier clase de errata.

### Prueba y resultado
`aguua` → `agua` y `llegann` → `llegan` obtuvieron distancia 1 y traducciones válidas en ambos idiomas con `motor-2`. La suite de `motor-3` confirmó ambas correcciones, la protección de `tiene` y la retención de `nos`.

### Archivos relacionados
`src/entrada/registro_correcciones.nim`, `tests/integracion/prueba_regresion_motor.nim`.

### Estado
Implementado y probado; cobertura automática limitada a la política definida.

## D034 — Parámetros del corrector versionados en motor-2

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Los umbrales de longitud y distancia de Levenshtein estaban fijados en Nim; cambiarlos requería recompilar.

### Alternativas
1. Conservar los límites en código.
2. Modificar directamente `motor-1`.
3. Crear una versión hija con parámetros de SQLite y mantener compatibilidad histórica.

### Decisión
Crear `motor-2` mediante `BD/reglas/motor_v2.sql`. Consultar cuatro parámetros `normalizacion.corrector.*` (longitudes mínima 4 y extendida 8, distancias básica 1 y extendida 2), y dos `sintaxis.corrector.duplicacion.*` (activación 1 y distancia máxima 1). Usar valores históricos de respaldo para versiones que no incluyen las reglas; las duplicaciones automáticas quedan desactivadas cuando faltan sus parámetros.

### Justificación
Permite modificar la política sin recompilar y conserva los registros de conocimiento previos. El respaldo histórico es una excepción explícita al traslado de valores fijos.

### Prueba y resultado
Con el mismo ejecutable y una copia de `motor-2`, desactivar la regla de duplicación retuvo `¿Quieres aguua?`; reactivarla produjo `agua` y traducciones válidas; poner ambos umbrales de distancia en cero volvió a retener la entrada. La suite de `motor-3` verificó activación y umbrales mediante transacciones.

### Archivos relacionados
`BD/reglas/motor_v2.sql`, `src/entrada/corrector.nim`, `src/entrada/registro_correcciones.nim`.

### Estado
Implementado y probado.

## D035 — Reglas de retrotraducción y compatibilidad histórica en motor-3

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
La retrotraducción todavía incluía decisiones fijas de pluralización, concordancia y tiempos. Una primera externalización dejó sin frases conjugadas a versiones antiguas.

### Alternativas
1. Mantener toda la política en Nim.
2. Exigir las nuevas reglas a todas las versiones, perdiendo reconstrucción histórica.
3. Crear `motor-3` y mantener un respaldo específico para `motor-1` y `motor-2`.

### Decisión
Crear `motor-3` como hija de `motor-2` y consultar siete reglas `sintaxis.retro.*`: vocales, referencias a reglas de plural tras vocal y consonante, persona nominal, cantidad singular, concordancia de `usted` y equivalencias del pasado. Reutilizar la morfología de SQLite. En versiones `motor-1` y `motor-2`, completar en memoria parámetros ausentes con sus valores históricos, sin alterar las tablas. Permitir seleccionar explícitamente la versión en las pruebas.

### Justificación
Separa las decisiones de la reconstrucción de su algoritmo, conserva las alternativas de pasado y evita perder la funcionalidad anterior. Los respaldos históricos no equivalen a una eliminación absoluta de valores fijos.

### Prueba y resultado
Se confirmó la cadena de versiones 7 → 8 → 9 y la compilación. La primera prueba con `motor-1` falló en presente y conjugación; al evaluar `motor-3` obtuvo 92/92. Tras restaurar compatibilidad, se aprobaron 92/92 en cada una de las tres versiones. En la regresión de `motor-3`, cambiar `sintaxis.retro.tiempo.pasado` a `preterito` eliminó la alternativa imperfecta sin recompilar.

### Archivos relacionados
`BD/reglas/motor_v3.sql`, `src/retrotraduccion/retrotraduccion.nim`, `tests/integracion/prueba_retrotraduccion.nim`.

### Estado
Implementado y probado en las tres versiones del motor.

## D036 — Pruebas automáticas de regresión y selección de versiones

**Fecha de documentación:** 2026-12-04 (revisión del 2026-12-04)
**Alcance:** Revisión y cierre del proyecto Axios.

### Problema
Las correcciones manualmente verificadas podían perderse en cambios posteriores y las pruebas predeterminadas podían seguir consultando `motor-1`.

### Alternativas
1. Conservar solo las trazas manuales.
2. Cambiar las condiciones de aceptación de las pruebas antiguas.
3. Añadir una suite independiente y permitir seleccionar las versiones sin eliminar las comprobaciones existentes.

### Decisión
Crear `prueba_regresion_motor.nim` y exponer el argumento de versión para los casos esperados, la validación semántica y la retrotraducción. Ejecutar los cambios experimentales de reglas sobre una copia, dentro de transacciones revertidas mediante `ROLLBACK`.

### Justificación
Permite detectar nuevas pérdidas semánticas y comprobar que SQLite modifica efectivamente el comportamiento. Mantener las baterías anteriores facilita la comparación histórica.

### Prueba y resultado
El 4 de diciembre, `prueba_regresion_motor.exe` reportó 8/8: `aguua`, `llegann`, protección de `tiene`, clítico, interrogativo preposicional, activación dinámica, umbrales y tiempo de retrotraducción. También se observaron 276/276 comprobaciones inversas acumuladas entre tres versiones y 8/8 semánticas en `motor-3`. Los 38 pares se habían verificado con `motor-1`; deben conservarse los resultados explícitos por versión en la regresión definitiva. No se contabilizan las ejecuciones repetidas como casos distintos.

### Archivos relacionados
`tests/integracion/prueba_regresion_motor.nim`, `tests/integracion/casos_esperados.nim`, `tests/integracion/prueba_semantica.nim`, `tests/integracion/prueba_retrotraduccion.nim`.

### Estado
Nueva suite aprobada; regresión integral y evidencias finales pendientes.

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
| D019 | Parser descendente recursivo y reglas en SQLite (`motor-1`) | Completado |
| D020 | Política de no invención: retención del verbo `ir` y desconocidas | Completado |
| D021 | Validadores independientes *Round-Trip* para Kethari y Ozh | Completado |
| D022 | Carga dinámica, separación de conceptos (`teka`/`mak`) e histórico por fecha | Completado |
| D023 | Retención de clíticos no representables | Implementado y probado |
| D024 | Corrección automática conservadora | Implementado y probado |
| D025 | Políticas de generación consultadas en SQLite | Implementado y probado |
| D026 | Validación semántica posterior a la generación | Implementado y probado |
| D027 | Retrotraducción como funcionalidad adicional | Implementado y probado |
| D028 | Regresión final y conservación de la base | Cierre integral pendiente |
| D029 | Reorganización de módulos y pruebas | Implementado; cierre pendiente |
| D030 | Interfaz gráfica local | Implementado; verificación final pendiente |
| D031 | Base principal y preparación de entrega | En proceso |
| D032 | Retención de interrogativos preposicionales no representables | Implementado y probado |
| D033 | Corrección general de duplicaciones accidentales | Implementado y probado |
| D034 | Parámetros del corrector versionados en motor-2 | Implementado y probado |
| D035 | Reglas de retrotraducción y compatibilidad histórica en motor-3 | Implementado y probado |
| D036 | Pruebas automáticas de regresión y selección de versiones | 8/8; cierre integral pendiente |
