# Bitácora de decisiones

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
Decisión documentada. El conversor quedó implementado en `src/datos_destino.nim`: 6 → `ti-vo` y 15 → `ra-sel`, con conversión inversa en `valorNumero`. `tests/prueba_sintaxis.nim` comprueba ambos sentidos y `tests/prueba_generadores.nim` comprueba `ra-sel` y `ti-vo` en oraciones completas.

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

## D016 — `anir` y `anul` en Kethari

**Fecha:** 2026-11-25  
**Responsables:** Santiago

### Problema
El léxico registra dos formas pendientes para `nosotros` en Kethari: `anir` y `anul`. El diccionario no indica cuándo usar cada una.

### Alternativas
1. Usar siempre `anul` y marcar `anir` como sinónimo no resuelto.
2. Decidir por contexto temporal usando las señales y la morfología verbal de la RI.
3. Retener toda oración con `nosotros` hasta que el manual defina la regla.

### Decisión
Usar `anir` con pretérito o prospectivo de pasado y `anul` con presente o futuro. La elección se registra en la traza de la RI.

### Justificación
La señal del día 6 usa `anir` con un verbo en pretérito (`vinok`). La señal del día 7 usa `anul` con un verbo en presente (`thal`). La morfología de Natalia ya entrega el tiempo verbal, por lo que no hace falta inventar una regla nueva en la base.

### Prueba y resultado
`Nosotros fuimos al hogar.` produce `anir hosk vinok`; `Nosotros queremos paz.` produce `anul parn thal`. Ambos casos quedan cubiertos en `tests/prueba_generadores.nim` y dejan la marca `D016` en la traza.

### Estado
Implementado y probado.

## D017 — Evidencialidad de Ozh

**Fecha:** 2026-11-25  
**Responsables:** Santiago

### Problema
Ozh exige un evidencial (`zi`, `tho` o `mar`), pero el texto de entrada en español no siempre dice cómo se conoció el hecho.

### Alternativas
1. Pedir siempre un valor explícito al usuario y rechazar la entrada si falta.
2. Usar `mar` cuando no hay señal observada y dejar constancia en la traza.
3. Omitir el evidencial y dejar que Juan lo complete.

### Decisión
La RI acepta `zi`, `tho` o `mar` cuando la señal los observa. Si no hay valor, el generador usa `mar` y añade una nota `D017` a la traza del candidato.

### Justificación
`mar` es el valor documentado como reportado en `reglas` y es el más seguro cuando solo se dispone del texto. La nota permite a Juan auditar el origen del valor sin alterar la salida.

### Prueba y resultado
Los casos 13 y 14 de `tests/prueba_generadores.nim` pasan `tho` y `zi` respectivamente. El caso 9 deja el campo vacío, produce `lom mar ʔen naʔ` y conserva la nota de traza.

### Estado
Implementado y probado.

## D018 — Parser descendente, contexto y contrato con Juan

**Fecha:** 2026-11-25  
**Responsables:** Santiago

### Problema
Convertir `ResultadoAnalisis` en una representación intermedia estable, sin duplicar léxico ni reglas, y producir candidatos que Juan pueda validar.

### Alternativas
1. Copiar el léxico a constantes Nim y traducir palabra por palabra.
2. Consumir solo los resultados de Natalia y las reglas de SQLite, con una gramática BNF documentada.
3. Generar directamente la cadena destino sin representación intermedia.

### Decisión
Consumir `ResultadoAnalisis`, `reglas` y `entradas_lexicas`. La BNF define la estructura; `src/sintactico.nim` construye la RI y `src/generador_kethari.nim` y `src/generador_ozh.nim` producen `Candidato`. El contrato expone `tipo`, `sujeto`, `verbo`, `objeto`, `cantidad`, `posesion`, `interrogativo`, `evidencial`, `motivosRetencion` y `traza`.

### Justificación
Mantiene una sola fuente de conocimiento, facilita la validación de Juan y permite retener casos ambiguos sin inventar formas. Los artículos, determinantes y adverbios se tratan como terminales gramaticales, no como léxico traducible. La valencia verbal decide si el sintagma posterior es objeto o sujeto; el plural se infiere de la forma documentada; `ir`/`ser` se desambiguan por contexto.

### Prueba y resultado
`tests/prueba_sintaxis.nim` verifica 7 casos de RI, incluyendo conversión numérica inversa, negación, perífrasis, posesión y retención por error. `tests/prueba_generadores.nim` verifica los 15 pares esperados. La regresión de Natalia sigue en 13 de 13.

### Estado
Implementado y probado. Pendiente la integración final de Juan en la consola.

## Resumen de decisiones

| Código | Decisión | Estado |
|---|---|---|
| D001 | Numeración de Kethari | Completado |
| D002 | Tildes y versiones del conocimiento | Completado |
| D003 | Vocabulario numérico del español | Completado |
| D004 | Composición de números en español | Completado |
| D005 | Diseño del AFD léxico y posiciones | Completado |
| D006 | Integración de números en oraciones | Completado |
| D007 | Distancia de Levenshtein | Completado |
| D008 | Corrección ortográfica y ambigüedades | Completado |
| D009 | Morfología verbal regular | Completado |
| D010 | Morfología verbal irregular | Completado |
| D011 | Reconocimiento de perífrasis verbales | Completado |
| D012 | Integración del análisis de palabras | Completado |
| D013 | Registro de correcciones ortográficas | Completado |
| D014 | Pruebas finales y entrega | Regresión completada; entrega formal pendiente |
| D015 | Organización de archivos y regresión con las nuevas rutas | Regresión completada; commit pendiente |
| D016 | `anir` y `anul` en Kethari | Implementado y probado |
| D017 | Evidencialidad de Ozh | Implementado y probado |
| D018 | Parser descendente, contexto y contrato con Juan | Implementado y probado; integración pendiente |
