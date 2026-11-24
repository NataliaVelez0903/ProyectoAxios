# Bitácora de decisiones

## D001 — Numeración de Kethari

**Fecha:** 2026-11-22
**Responsables:** Natalia Velez Orjuela

### Problema
El manual solo proporciona dígitos de cero a cinco,
pero necesitamos representar cantidades mayores.

### Alternativas
1. Interpretar que es decimal y faltan cuatro dígitos.
2. Interpretar que utiliza base seis.

### Decisión
Usar base seis para Kethari.

### Justificación
La señal “ra-sel” representa quince:
2 × 6 + 3 = 15.

La señal “ti-vo” representa seis:
1 × 6 + 0 = 6.

### Prueba
Comprobar que el conversor genera:

- 6 → ti-vo
- 15 → ra-sel

Comprobar también la conversión inversa.

### Estado y resultado
La decisión sobre el sistema de numeración se encuentra
documentada.

La implementación del conversor de Kethari corresponde
a la fase de generación de traducciones.


## D002 — Tildes y versiones del conocimiento

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Aceptar entradas sin tildes sin perder información del texto
original ni cambiar la interpretación de preguntas anteriores.

### Alternativas
1. Eliminar las tildes del texto utilizado para el análisis.
2. Conservarlas y generar una clave adicional para las búsquedas.

### Decisión
Conservar las tildes y la ñ en el texto analizado.

Configurar equivalencias sin acentos para las búsquedas y
separar los signos sin eliminarlos.

Guardar estas reglas en normalizacion-1, conservando inicial-1.

### Justificación
Eliminar las tildes puede confundir formas como envío y envió.

Las versiones permiten conservar el conocimiento utilizado
anteriormente.

### Prueba y resultado
La consulta de reglas devuelve 32 para inicial-1 y 42 para
normalizacion-1.

La comprobación de claves foráneas no devuelve errores.

Se verificó en Nim la separación de signos y la conservación
de tildes.

La pregunta 8, procesada con normalizacion-1, almacenó
“¿ cuándo vendrán ustedes ?” y conservó el texto original.

### Estado
Implementado y probado.


## D003 — Vocabulario numérico del español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El sistema necesita reconocer números escritos en español,
incluyendo palabras con tildes, variantes de género y palabras
que pueden tener más de una interpretación.

### Alternativas
1. Escribir directamente el vocabulario numérico en el código Nim.
2. Almacenar el vocabulario como reglas en SQLite y consultarlo
   desde Nim.

### Decisión
Almacenar el vocabulario numérico en SQLite mediante una nueva
versión del conocimiento llamada numeros-1.

Clasificar las palabras numéricas en los siguientes grupos:

- Cero.
- Unidades.
- Unidades ambiguas.
- Números simples.
- Decenas.
- Centenas.
- Centenas exactas.
- Millares.
- Conectores.

También se establecen los límites mínimo y máximo de las
cantidades admitidas, correspondientes a 0 y 9999.

### Justificación
Guardar el vocabulario en la base de datos permite modificar
o ampliar el conocimiento sin tener que cambiar directamente
el código fuente.

La clasificación facilita la construcción de números compuestos.

Se decidió utilizar Option en Nim para diferenciar una palabra
desconocida, un número con valor cero y un conector sin valor
numérico.

Las palabras “un” y “una” se clasifican como ambiguas porque
pueden funcionar como artículos o como números.

### Prueba y resultado
Se verificó la carga de numeros-1, obteniendo 105 reglas,
104 entradas léxicas y 16 dígitos.

La comprobación de integridad y claves foráneas no presentó
errores.

Mediante prueba_numeros.nim se comprobó el reconocimiento de:

- quince
- dieciseis
- VEINTIDÓS
- cero
- un
- una
- ciento
- quinientas
- mil

También se comprobó el reconocimiento del conector “y” y el
tratamiento de “agua” como palabra no numérica.

### Estado
Implementado y probado.


## D004 — Composición de números en español

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Reconocer palabras numéricas de manera individual no es
suficiente para interpretar cantidades compuestas como
“treinta y dos” o “dos mil quince”.

También es necesario evitar que el programa acepte expresiones
numéricas incorrectas.

### Alternativas
1. Sumar directamente los valores de las palabras reconocidas.
2. Aplicar reglas de composición según el grupo numérico
   al que pertenece cada palabra.

### Decisión
Implementar funciones en numeros.nim para convertir unidades,
decenas, centenas y millares.

Utilizar el vocabulario almacenado en SQLite y comprobar que
el resultado se encuentre entre 0 y 9999.

Mantener la ambigüedad de “un” y “una” cuando aparecen de
manera aislada.

Rechazar las expresiones que no cumplan con las reglas
de composición implementadas.

### Justificación
Sumar directamente los valores permitiría aceptar expresiones
incorrectas como “treinta y quince”.

Separar el procesamiento de decenas, centenas y millares
facilita la validación de las cantidades y permite organizar
el código en funciones más pequeñas.

Además, consultar los límites desde SQLite evita establecerlos
directamente en el código del conversor.

### Prueba y resultado
Se creó prueba_composicion.nim para comprobar expresiones
válidas, inválidas y ambiguas.

Algunos casos válidos son:

- cero → 0
- quince → 15
- dieciseis → 16
- treinta y dos → 32
- ciento cinco → 105
- doscientos quince → 215
- mil → 1000
- dos mil quince → 2015
- dos mil trescientos cuarenta y cinco → 2345
- nueve mil novecientos noventa y nueve → 9999

Algunos casos inválidos son:

- treinta y quince
- treinta dos
- cien cinco
- ciento
- dos mil mil
- uno mil
- diez mil
- mil cero

También se comprueba que “un” y “una” no se conviertan
automáticamente cuando aparecen de manera aislada.

### Estado
Implementado y probado.

La integración del reconocimiento numérico dentro de
oraciones completas se desarrolla en la decisión D006.


## D005 — Diseño del AFD léxico y posiciones

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El sistema necesita separar las oraciones en unidades léxicas
para que puedan ser procesadas por las siguientes fases.

También es necesario conservar las posiciones de los tokens
para registrar correcciones y posibles errores.

### Alternativas
1. Utilizar expresiones regulares.
2. Utilizar un generador automático de analizadores léxicos.
3. Construir manualmente un autómata finito determinista.

### Decisión
Implementar un AFD manual en Nim, dentro del archivo lexico.nim.

El analizador reconoce cuatro tipos de tokens:

- Palabras.
- Números.
- Signos.
- Elementos desconocidos.

Cada token almacena su tipo, lexema, posición inicial y
posición final.

Las posiciones comienzan en cero y el extremo final es
exclusivo. Se trabaja con caracteres Unicode sobre el texto
normalizado.

### Justificación
Construir el AFD manualmente permite controlar las transiciones
entre estados y cumplir con los requisitos del proyecto.

El uso de Unicode permite manejar correctamente las tildes,
la ñ y los signos de interrogación del español.

Conservar las posiciones facilita el registro posterior de
correcciones y errores sin perder la ubicación de los tokens.

### Prueba y resultado
Se ejecutó prueba_lexico.nim para verificar:

- Reconocimiento de palabras con tildes.
- Reconocimiento de números escritos con dígitos.
- Separación de signos de puntuación.
- Posiciones iniciales y finales.
- Identificación de caracteres desconocidos.
- Identificación de combinaciones de letras y números.
- Procesamiento de entradas vacías.

Resultado: Pruebas del AFD lexico: OK.

### Estado
Implementado y probado.


## D006 — Integración de números en oraciones

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El conversor numérico solamente interpretaba cantidades
ingresadas de manera independiente.

Era necesario reconocer números dentro de oraciones completas
sin perder las posiciones de las palabras.

### Alternativas
1. Reemplazar directamente las palabras numéricas por su valor.
2. Conservar los tokens originales y almacenar por separado
   las posibles interpretaciones numéricas.

### Decisión
Integrar el analizador léxico con el conversor numérico mediante
el módulo numeros_en_texto.nim.

Conservar los tokens originales y registrar el valor numérico,
las posiciones y los tokens que forman cada cantidad.

Clasificar las expresiones numéricas en tres estados:

- Válido.
- Ambiguo.
- No convertido.

También se decidió reconocer números escritos directamente
con dígitos y comprobar que estén dentro de los límites
establecidos en SQLite.

### Justificación
Conservar los tokens originales permite que las siguientes
fases del procesamiento puedan consultar las palabras que
forman cada cantidad.

Las palabras ambiguas como “un” y “una” no deben reemplazarse
automáticamente, ya que su interpretación depende del contexto.

Separar las interpretaciones numéricas del texto original
evita perder información durante el análisis.

### Prueba y resultado
Se creó prueba_numeros_texto.nim para comprobar los siguientes
casos:

- tenemos dos mil quince libros → 2015
- llegan treinta y dos personas → 32
- necesitamos cien litros → 100
- tenemos veintidos libros → 22
- llegan 15 personas → 15
- tenemos cero errores → 0
- nueve mil novecientos noventa y nueve → 9999
- tenemos una casa → ambiguo
- tenemos treinta y quince libros → no convertido
- tenemos 10000 libros → no convertido

También se verificó el reconocimiento de cantidades separadas,
las posiciones de los tokens y las oraciones sin números.

Durante la implementación se presentó un error porque el módulo
numeros_en_texto.nim intentaba importarse a sí mismo.

Se solucionó separando correctamente el código del módulo
y el archivo encargado de ejecutar las pruebas.

Resultado: Pruebas de numeros en oraciones: OK.

### Estado
Implementado y probado.

La integración con los demás módulos de análisis se
desarrolla en la decisión D012.

No se contempla todavía el reconocimiento de cantidades
escritas con separadores de miles.


## D007 — Distancia de Levenshtein

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El sistema necesita identificar posibles errores de escritura
en las palabras ingresadas por el usuario.

Una comparación exacta no permite reconocer palabras que
contienen caracteres incorrectos, adicionales o faltantes.

### Alternativas
1. Comparar las palabras únicamente por coincidencia exacta.
2. Utilizar una librería externa de corrección ortográfica.
3. Implementar manualmente la distancia de Levenshtein.

### Decisión
Implementar manualmente la distancia de Levenshtein mediante
programación dinámica en el archivo levenshtein.nim.

El algoritmo utiliza una matriz para calcular la cantidad
mínima de operaciones necesarias para transformar una palabra
en otra.

Las operaciones permitidas son:

- Inserción de caracteres.
- Eliminación de caracteres.
- Sustitución de caracteres.

Cada operación tiene un costo de uno, mientras que los
caracteres iguales tienen un costo de cero.

También se decidió utilizar caracteres Unicode para manejar
correctamente las tildes y la letra ñ.

### Justificación
Levenshtein permite medir la diferencia entre dos palabras
y encontrar posibles correcciones dentro del vocabulario.

Implementar el algoritmo manualmente permite comprender
su funcionamiento y controlar sus resultados sin depender
de librerías externas de corrección ortográfica.

Una distancia pequeña indica similitud entre palabras,
pero no garantiza que una palabra deba ser corregida.

### Prueba y resultado
Se creó prueba_levenshtein.nim para verificar los siguientes
casos:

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

También se comprobó que la distancia sea simétrica.

Resultado: Pruebas de Levenshtein: OK.

Commit: faaf090.

### Estado
Implementado y probado.


## D008 — Corrección ortográfica y manejo de ambigüedades

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Aunque Levenshtein permite encontrar palabras similares,
no todas las coincidencias representan una corrección válida.

El sistema debe evitar modificar palabras correctas y debe
conservar las diferentes alternativas cuando existan varios
candidatos con la misma distancia.

Además, una palabra que no aparece en el vocabulario
almacenado no necesariamente está mal escrita.

### Alternativas
1. Reemplazar automáticamente cada palabra por el candidato
   con menor distancia.
2. Seleccionar el primer candidato cuando existan empates.
3. Conservar las palabras válidas y generar sugerencias,
   manteniendo las alternativas cuando exista ambigüedad.

### Decisión
Implementar el corrector ortográfico en corrector.nim,
utilizando el vocabulario español de SQLite y la distancia
de Levenshtein.

Agregar la función cargarVocabularioEspanol en base_datos.nim
para consultar las palabras almacenadas en la versión del
conocimiento seleccionada.

Complementar el vocabulario con las palabras numéricas
almacenadas en la tabla reglas.

El proceso de evaluación sigue este orden:

1. Buscar una coincidencia exacta.
2. Buscar coincidencias mediante claves sin tildes.
3. Calcular la distancia de Levenshtein.
4. Conservar los candidatos con menor distancia.
5. Identificar si existe una sugerencia única o un empate.

Se establecieron inicialmente los siguientes límites:

| Longitud de la palabra | Distancia máxima |
|---|---:|
| De 1 a 3 caracteres | 0 |
| De 4 a 7 caracteres | 1 |
| 8 caracteres o más | 2 |

Los resultados se clasifican en cinco estados:

- ecValida: existe una coincidencia exacta.
- ecEquivalente: existe una coincidencia mediante la clave
  de búsqueda sin tildes.
- ecSugerida: existe un único candidato cercano.
- ecAmbigua: existen varias alternativas.
- ecDesconocida: no se encontraron candidatos dentro de
  los límites establecidos.

Las correcciones se presentan como sugerencias y no se
aplican automáticamente.

### Justificación
Una palabra válida no debe modificarse solamente porque
exista otra palabra similar.

Por ejemplo, “caza” y “casa” tienen una distancia de uno,
pero ambas pueden ser palabras válidas.

También existen palabras cuya interpretación cambia según
la posición de la tilde, como “envío” y “envió”.

Conservar los candidatos permite que las siguientes fases
del procesamiento puedan resolver las ambigüedades mediante
el contexto de la oración.

Limitar la distancia de Levenshtein según la longitud de
las palabras reduce la cantidad de sugerencias poco confiables.

### Prueba y resultado
Se ejecutó prueba_corrector.nim.

Se cargaron 99 palabras utilizando el vocabulario y las
reglas numéricas de SQLite.

Con un vocabulario controlado se obtuvieron los siguientes
resultados:

| Entrada | Estado | Distancia | Candidatos |
|---|---|---:|---|
| agua | ecValida | 0 | agua |
| aguat | ecSugerida | 1 | agua |
| llegn | ecSugerida | 1 | llegan |
| cuando | ecEquivalente | 0 | cuándo |
| envio | ecAmbigua | 0 | envío, envió |
| pato | ecAmbigua | 1 | gato, rato |
| caza | ecValida | 0 | caza |
| xyz | ecDesconocida | -1 | Ninguno |

También se comprobó la conexión con el vocabulario real
de SQLite y el reconocimiento de palabras numéricas.

Resultado: Pruebas del corrector: OK.

Commit: 112830e.

### Estado
Implementado y probado.

La incorporación de formas verbales al corrector se
desarrolla en la decisión D012.

El registro de correcciones aceptadas se desarrolla
en la decisión D013.


## D009 — Morfología verbal regular

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El vocabulario inicial contiene los verbos en infinitivo,
pero las oraciones pueden incluir diferentes conjugaciones.

Es necesario reconocer sus características morfológicas
sin perder las posibles interpretaciones.

### Alternativas
1. Almacenar individualmente todas las conjugaciones.
2. Generar las conjugaciones mediante reglas de terminación.
3. Identificar los verbos únicamente por su infinitivo.

### Decisión
Almacenar las terminaciones verbales en SQLite mediante
una nueva versión denominada morfologia-1.

Incorporar 72 reglas correspondientes a los grupos ar,
er e ir, cuatro tiempos verbales y seis combinaciones
de persona y número.

Los tiempos verbales admitidos son:

- Presente.
- Pretérito perfecto simple.
- Pretérito imperfecto.
- Futuro simple.

Implementar el módulo morfologia.nim para generar
conjugaciones e identificar:

- Forma verbal.
- Infinitivo.
- Raíz base.
- Terminación.
- Persona.
- Número.
- Tiempo verbal.

Inicialmente se reconocen los siguientes verbos:

- escuchar
- esperar
- hablar
- llegar
- visitar

También se contempla el ajuste ortográfico de los verbos
terminados en gar, como llegar a llegué.

Conservar todas las interpretaciones cuando una forma
verbal sea ambigua.

### Justificación
Las reglas de terminación permiten generar conjugaciones
sin almacenar individualmente cada forma verbal.

Mantener las reglas en SQLite facilita la ampliación
del conocimiento.

Una palabra como “hablamos” puede representar presente
o pretérito, por lo que no se debe seleccionar una
interpretación sin considerar el contexto.

### Prueba y resultado
La versión morfologia-1 contiene 177 reglas, de las
cuales 72 corresponden a la morfología verbal regular.

La base no presentó errores de integridad ni de
claves foráneas.

Se creó prueba_morfologia.nim para verificar la generación
de conjugaciones, sus características morfológicas,
las entradas sin tildes y las posibles ambigüedades.

Se generan 125 registros morfológicos correspondientes
a cinco infinitivos y sus conjugaciones.

Algunos ejemplos son:

| Forma | Infinitivo | Persona | Número | Tiempo |
|---|---|---:|---|---|
| llegas | llegar | 2 | Singular | Presente |
| llegaron | llegar | 3 | Plural | Pretérito |
| llegaban | llegar | 3 | Plural | Imperfecto |
| llegarán | llegar | 3 | Plural | Futuro |
| escuchan | escuchar | 3 | Plural | Presente |
| llegué | llegar | 1 | Singular | Pretérito |

También se comprueba la ambigüedad de “hablamos” y “llego”.

### Estado
Implementado y probado según la confirmación de las pruebas.


## D010 — Morfología verbal irregular

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
No todos los verbos del español pueden conjugarse mediante
las terminaciones de los verbos regulares.

Aplicar las mismas reglas a todos los verbos produciría
formas incorrectas como “quero” o “veno”.

### Alternativas
1. Aplicar reglas regulares a todos los verbos.
2. Escribir excepciones directamente en el código Nim.
3. Almacenar las conjugaciones especiales en SQLite.

### Decisión
Crear la versión morfologia-2 para incorporar la clasificación
de los verbos y sus conjugaciones explícitas.

Se incluyen 12 reglas de clasificación verbal y 168 reglas
correspondientes a las conjugaciones de:

- enviar
- estar
- querer
- ser
- venir
- ver
- ir

El verbo enviar se almacena explícitamente por sus
particularidades de acentuación.

El verbo ir se incorpora para reconocer construcciones
verbales como “van a llegar”.

Se mantiene la raíz base asociada al infinitivo y no se
establece una terminación cuando la forma irregular no
se obtiene mediante una regla regular.

La clasificación de los verbos se consulta desde SQLite.

### Justificación
Almacenar las conjugaciones especiales evita generar
formas verbales inexistentes.

Guardar esta información en SQLite permite ampliar el
conocimiento sin modificar directamente el código fuente.

También se conservan las interpretaciones ambiguas.

Por ejemplo, “fui” puede corresponder a ser o ir.

### Prueba y resultado
Se creó prueba_morfologia_irregular.nim para verificar
el reconocimiento de formas como:

- quiero
- quisieron
- querrán
- estoy
- estuvieron
- vengo
- vendrán
- soy
- somos
- veo
- voy
- van
- envío
- envió

También se comprueba el reconocimiento de entradas sin
tildes y la conservación de las interpretaciones de
palabras como “fui” y “envio”.

La versión morfologia-2 contempla 357 reglas, de las
cuales 252 corresponden a información morfológica.

El analizador genera 300 registros verbales correspondientes
a 12 infinitivos y sus conjugaciones.

### Estado
Implementado y probado según la confirmación de las pruebas.


## D011 — Reconocimiento de perífrasis verbales

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El análisis individual de verbos no permite reconocer
construcciones formadas por varias palabras, como
“van a llegar”.

Es necesario identificar estas construcciones conservando
los tokens originales y sus posiciones.

### Alternativas
1. Analizar cada verbo de manera independiente.
2. Reemplazar los componentes por una única forma verbal.
3. Reconocer la construcción y almacenar su interpretación
   sin modificar los tokens originales.

### Decisión
Crear la versión morfologia-3 e incorporar cuatro reglas
para reconocer la construcción ir + a + infinitivo.

Implementar el módulo perifrasis.nim para identificar:

- Verbo auxiliar.
- Verbo principal.
- Raíz base del verbo principal.
- Persona.
- Número.
- Posible interpretación temporal.
- Posiciones inicial y final.
- Tokens que forman la construcción.

Reconocer el auxiliar en presente e imperfecto.

Conservar la propiedad requiereContexto para indicar
que la interpretación todavía puede depender del
contexto de la oración.

### Justificación
Construcciones como “van a llegar” pueden expresar una
acción futura que no se reconoce analizando únicamente
las palabras de manera independiente.

Conservar los tokens y las posibles interpretaciones
permite entregar información completa al analizador
sintáctico sin asumir sus responsabilidades.

Almacenar las reglas en SQLite permite mantener
versionado el conocimiento del español.

### Prueba y resultado
Se creó prueba_perifrasis.nim para verificar:

- voy a llegar
- vas a hablar
- va a enviar
- vamos a escuchar
- van a venir
- van a llegar
- iban a llegar

También se comprobaron las posiciones dentro de las
oraciones, las construcciones incompletas y el
reconocimiento de varias perífrasis en una misma oración.

La versión morfologia-3 incorpora cuatro reglas nuevas
sobre las 357 reglas de morfologia-2, para un total
esperado de 361 reglas.

Las pruebas del módulo finalizaron correctamente.

### Estado
Implementado y probado.


## D012 — Integración del análisis de palabras

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Los módulos de normalización, análisis léxico, números,
corrección ortográfica y morfología funcionaban de manera
independiente.

El corrector tampoco reconocía todas las conjugaciones
verbales válidas.

### Alternativas
1. Integrar toda la lógica directamente en axios.nim.
2. Crear un módulo independiente que coordine las fases
   de análisis de palabras.

### Decisión
Crear analisis_palabras.nim para integrar los módulos
desarrollados.

Incorporar las formas verbales generadas al vocabulario
del corrector ortográfico.

Utilizar la estructura ResultadoAnalisis para conservar:

- Texto original.
- Texto normalizado.
- Tokens con sus posiciones.
- Cantidades numéricas.
- Sugerencias ortográficas.
- Interpretaciones morfológicas.
- Posibles perífrasis verbales.

No modificar automáticamente los tokens ni seleccionar
una interpretación cuando exista ambigüedad.

### Justificación
Centralizar el análisis en un módulo independiente
facilita las pruebas y permite entregar sus resultados
al analizador sintáctico sin depender de su implementación.

Incorporar las conjugaciones al vocabulario evita que
el corrector sugiera modificar formas verbales válidas.

### Prueba y resultado
Se creó prueba_integracion.nim para verificar el
funcionamiento conjunto de los módulos.

Se comprobó el análisis de entradas como:

- ¿Cuándo van a llegar treinta y dos?
- Ellos llegaron.
- Nosotros hablamos.
- Yo fui.
- envio
- aguat
- llegn
- Tenemos una nave.
- xyz

En la primera oración se reconoce la cantidad 32 y
la construcción verbal “van a llegar”.

También se comprobaron las conjugaciones válidas,
las sugerencias ortográficas, las ambigüedades,
la conservación de los tokens y las entradas vacías.

Resultado informado: Pruebas de integracion: OK.

### Estado
Implementado y probado.

La aplicación y el registro de correcciones aceptadas
se desarrollan en la decisión D013.


## D013 — Registro de correcciones ortográficas

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
El corrector ortográfico identifica posibles errores y
genera sugerencias, pero es necesario registrar las
correcciones que sean aceptadas.

También se debe conservar el texto original, las posiciones
de las palabras y la información del procesamiento.

### Alternativas
1. Reemplazar automáticamente las palabras incorrectas.
2. Modificar el texto original almacenado en SQLite.
3. Aplicar únicamente las correcciones aceptadas y
   registrar sus cambios de manera independiente.

### Decisión
Implementar el módulo registro_correcciones.nim para
aplicar y almacenar las correcciones aceptadas.

Cada corrección registra:

- Identificador de la pregunta.
- Posición inicial.
- Posición final exclusiva.
- Palabra original.
- Palabra corregida.
- Distancia utilizada por el corrector.

Utilizar las tablas preguntas, correcciones y trazas
que ya existen en SQLite.

Conservar el texto original y el texto normalizado.

Almacenar el resultado de las correcciones en el
campo texto_corregido.

Validar que las correcciones seleccionadas correspondan
a los candidatos generados por el corrector.

Utilizar transacciones para evitar registros incompletos
cuando se presente un error.

### Justificación
Una sugerencia ortográfica no representa necesariamente
una corrección correcta.

Conservar las alternativas permite evitar cambios
incorrectos cuando exista ambigüedad.

Registrar las correcciones facilita el seguimiento
del procesamiento de cada pregunta.

El uso de transacciones permite mantener la
consistencia de los registros de SQLite.

### Prueba y resultado
Se creó prueba_correcciones.nim para verificar:

- Aplicación de correcciones aceptadas.
- Conservación del texto original.
- Conservación del texto normalizado.
- Registro del texto corregido.
- Registro de posiciones Unicode.
- Rechazo de candidatos no permitidos.
- Prevención de registros duplicados.
- Conservación de palabras válidas.
- Registro de trazas.
- Análisis morfológico del texto corregido.

Caso de prueba:

Texto original: año aguat envio
Texto corregido: año agua envió

Correcciones comprobadas:

| Original | Reemplazo | Inicio | Fin | Distancia |
|---|---|---:|---:|---:|
| aguat | agua | 4 | 9 | 1 |
| envio | envió | 10 | 15 | 0 |

La distancia de envio a envió es cero porque corresponde
a una equivalencia mediante la clave de búsqueda sin tildes.

Las posiciones corresponden al texto normalizado antes
de aplicar las correcciones.

Las pruebas se realizan utilizando una copia temporal
de la base de datos para proteger los registros existentes.

Resultado informado: Pruebas de registro de correcciones: OK.

### Estado
Implementado y probado.

Queda pendiente realizar las pruebas finales de regresión
y preparar la entrega al analizador sintáctico.


## D014 — Pruebas finales y entrega del análisis de palabras

**Fecha:** 2026-11-24
**Responsables:** Natalia Velez Orjuela

### Problema
Aunque los módulos fueron desarrollados y probados de manera
individual y conjunta, es necesario realizar una comprobación
final antes de entregar los resultados al analizador sintáctico.

También se necesita establecer qué información recibe
la siguiente fase del proyecto.

### Alternativas
1. Entregar los módulos sin ejecutar nuevamente las pruebas.
2. Ejecutar todas las pruebas de regresión y documentar
   la estructura de los resultados entregados.
3. Integrar directamente las funcionalidades de los demás
   integrantes dentro del módulo de análisis de palabras.

### Decisión
Realizar las pruebas finales de los módulos correspondientes
a Natalia, utilizando una copia temporal de SQLite.

Verificar que los cambios realizados no afecten el
funcionamiento de los módulos anteriores.

Entregar a Santiago el módulo analisis_palabras.nim,
la estructura ResultadoAnalisis y los módulos necesarios
para utilizar sus resultados.

También se entrega registro_correcciones.nim para aplicar
y registrar las correcciones aceptadas.

La información entregada comprende:

- Texto original.
- Texto normalizado.
- Texto corregido, cuando corresponda.
- Tokens y sus posiciones.
- Cantidades numéricas.
- Evaluaciones ortográficas.
- Sugerencias de corrección.
- Correcciones aceptadas.
- Interpretaciones morfológicas.
- Posibles perífrasis verbales.
- Ambigüedades detectadas.

No implementar el análisis sintáctico, la representación
intermedia, la generación de traducciones ni su validación,
debido a que corresponden a otras fases del proyecto.

### Justificación
Las pruebas de regresión permiten comprobar que los nuevos
cambios no afecten funcionalidades que ya se encontraban
implementadas.

Definir la estructura de los resultados facilita la
integración entre los integrantes del equipo.

Conservar las ambigüedades permite que el analizador
sintáctico utilice el contexto para seleccionar una
interpretación cuando sea necesario.

### Pruebas finales

| Archivo de prueba | Funcionalidad |
|---|---|
| prueba_bd.nim | Conexión y consultas a SQLite |
| prueba_registro.nim | Registro de preguntas |
| prueba_numeros.nim | Reconocimiento numérico |
| prueba_composicion.nim | Composición de números |
| prueba_lexico.nim | AFD léxico |
| prueba_numeros_texto.nim | Números en oraciones |
| prueba_levenshtein.nim | Distancia entre palabras |
| prueba_corrector.nim | Corrección ortográfica |
| prueba_morfologia.nim | Morfología regular |
| prueba_morfologia_irregular.nim | Morfología irregular |
| prueba_perifrasis.nim | Perífrasis verbales |
| prueba_integracion.nim | Integración de módulos |
| prueba_correcciones.nim | Registro de correcciones |

También se debe verificar la integridad de SQLite
mediante:

- PRAGMA integrity_check;
- PRAGMA foreign_key_check;

Resultado esperado:

- 13 pruebas ejecutadas correctamente.
- Base de datos sin errores de integridad.
- Base de datos sin errores de claves foráneas.
- Conservación de las versiones del conocimiento.

### Estado y resultado
Los módulos correspondientes a Natalia se encuentran
implementados.

Pendiente confirmar el resultado de las 13 pruebas
finales y realizar la entrega formal a Santiago.


## Resumen de decisiones

| Código | Decisión | Estado |
|---|---|---|
| D001 | Numeración de Kethari | Decisión documentada |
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
| D014 | Pruebas finales y entrega | Pendiente de confirmación |