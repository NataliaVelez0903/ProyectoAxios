# Proyecto Axios — Traductor Español → Kethari y Ozh

Compilador-traductor de línea de comandos desarrollado en **Nim** con base de conocimiento versionada en **SQLite**, diseñado para traducir preguntas y afirmaciones en español a las lenguas **Kethari** (SOV, base 6) y **Ozh** (VSO, base 10) diseñado para respetar las tres condiciones de Axios: ninguna pregunta se pierde, ninguna traducción se aprueba sin validación *Round-Trip* independiente y ninguna palabra se inventa.

Funciona **100 % local y sin conexión**, usando únicamente la biblioteca estándar de Nim (`std/*`) y `db_connector/db_sqlite`, sin librerías de NLP, generadores de parsers ni APIs externas.

---

## Requisitos

- **Nim** (probado en Nim 2.2.12) y **Nimble**.
- **SQLite 3** (`sqlite3` en `PATH`, con soporte para `readfile()`).
- Conector SQLite para Nim:

```sh
nimble install db_connector
```

---

## Estructura del proyecto

```text
ProyectoAxios/
├── senales_semana1.txt                  # Señales oficiales semana 1 (manual 0.7)
├── senales_semana2.txt                  # Señales y corrección teka semana 2 (manual 0.8)
└── axios/
    ├── BD/
    │   ├── inicializar.sql              # Script maestro reproducible de creación de BD
    │   ├── schema.sql                   # Tablas fuentes y versiones_conocimiento
    │   ├── fuentes_campos.sql           # Metadatos de señales (día, voz, decodificador)
    │   ├── carga_inicial.sql            # Manual 0.7 y 15 señales iniciales
    │   ├── lexico*.sql                  # Conceptos y entradas léxicas (es, kethari, ozh)
    │   ├── categorias_gramaticales.sql  # Categorías gramaticales
    │   ├── numeros.sql                  # Sistemas base 6 (Kethari) y base 10 (Ozh)
    │   ├── finalizar_bd.sql             # Tablas de trazas, cargas, correcciones_lexicas, vistas y triggers
    │   ├── normalizacion_v1.sql         # Versión normalizacion-1
    │   ├── numeros_v1.sql               # Versión numeros-1 (0..9999 en letras)
    │   ├── morfologia_v1.sql..v3.sql    # Versiones morfologia-1..3 (regular, irregular, perífrasis)
    │   ├── motor_v1.sql                 # Versión motor-1 (reglas de sintaxis, plurales, clusividad)
    │   └── manual_0_7.txt               # Texto fuente del manual 0.7
    ├── docs/
    │   ├── BITACORA.MD                  # Bitácora fechada de decisiones (D001–D022)
    │   ├── GRAMATICA_BNF.md             # Gramática BNF fiel 1 a 1 al parser descendente recursivo
    │   └── MEMORIA.md                   # Memoria técnica (AFD, BNF, diagrama ER, errores, declaración IA)
    ├── src/
    │   ├── axios.nim                    # CLI principal (traducir, retrotraducir, cargar, historial, palabra)
    │   ├── base_datos.nim               # Conexión SQLite, consultas históricas y persistencia de 8 fases
    │   ├── normalizador.nim             # Fase 1: minúsculas, espacios, miles (9.999), signos y claves
    │   ├── lexico.nim                   # Fase 2: AFD léxico manual con posiciones Unicode
    │   ├── numeros.nim                  # Composición numérica en letras (0..9999)
    │   ├── numeros_en_texto.nim         # Reconocimiento numérico dentro de oraciones
    │   ├── levenshtein.nim              # Fase 3: distancia de Levenshtein manual (DP)
    │   ├── corrector.nim                # Evaluador ortográfico (tildes, ñ, Levenshtein sin alterar válidas)
    │   ├── registro_correcciones.nim    # Aplicación segura y persistencia de correcciones
    │   ├── morfologia.nim               # Fase 4: morfología verbal regular e irregular desde SQLite
    │   ├── perifrasis.nim               # Reconocimiento de futuro perifrástico "ir + a + infinitivo"
    │   ├── analisis_palabras.nim        # Integración de las fases de entrada (Fases 1–4)
    │   ├── representacion_intermedia.nim# Fase 6: RI neutra por entidad (sujeto/objeto independientes)
    │   ├── sintactico.nim               # Fase 5: parser descendente recursivo fiel a la BNF
    │   ├── datos_destino.nim            # Carga de léxico, reglas y conversión numérica base 6 / base 10
    │   ├── generador_kethari.nim        # Fase 7a: generador Kethari (SOV, -esh, nu-, -ok/-ime, ka, anir/anul)
    │   ├── generador_ozh.nim            # Fase 7b: generador Ozh (VSO, zi/mar/tho, ʔoka/venu, ne, ʔa-)
    │   ├── validador_kethari.nim        # Fase 8a: AFD + parser descendente recursivo independiente Kethari
    │   ├── validador_ozh.nim            # Fase 8b: AFD + parser descendente recursivo independiente Ozh
    │   ├── validador_semantico.nim     # Fase 8: contraste de la RI y los tokens de destino
    │   ├── retrotraduccion.nim         # Análisis inverso y reconstrucción orientativa en español
    │   └── cargar_conocimiento.nim      # Cargador dinámico de archivos SENAL / CORRECCION sin recompilar
    ├── tests/
    │   ├── casos_esperados.nim          # 38 pares bilingües completos (ejecutable directamente)
    │   ├── prueba_integracion.nim       # Suite integral: 8 fases, 38 pares, retenciones, Round-Trip y semana 2
    │   ├── prueba_semantica.nim       # Casos de predicados correctos y alterados
    │   ├── prueba_retrotraduccion.nim # Reconocimiento inverso y casos específicos
    │   └── prueba_*.nim                 # Pruebas unitarias por módulo
    ├── nim.cfg                          # --path:"src" y --outdir:"build"
    └── README.md
```

---

## 1. Inicialización de la Base de Datos SQLite

Desde la raíz del proyecto `axios/`, para crear una base nueva (no se debe borrar una base con historial):

```powershell
cd BD
if (Test-Path BaseAxios_verificada.db) {
    throw "La base ya existe. Conserva el historial y usa otro nombre para una inicialización nueva."
}
sqlite3 BaseAxios_verificada.db ".read inicializar.sql"
```

Verificación obligatoria de integridad:

```powershell
sqlite3 BaseAxios_verificada.db "PRAGMA integrity_check; PRAGMA foreign_key_check;"
```

Salida esperada: `ok` y ninguna fila de error en claves foráneas. La base queda inicializada con 7 versiones encadenadas (`inicial-1` → `normalizacion-1` → `numeros-1` → `morfologia-1` → `morfologia-2` → `morfologia-3` → `motor-1`).

---

## 2. Compilación de la CLI

Regresa a la raíz `axios/` (`cd ..` si estás en `BD/`):

```powershell
New-Item -ItemType Directory -Force -Path build
nim c --out:build/axios.exe src/axios.nim
```

El ejecutable queda en `build/axios.exe` (o `build/axios` en Linux/macOS).

---

## 3. Uso de la Interfaz de Línea de Comandos (CLI)

Todas las órdenes usan por defecto `BD/BaseAxios_verificada.db` (se puede indicar otra base con `--bd <ruta>`). En PowerShell, para visualizar correctamente los caracteres Unicode de Ozh (`ʔ`, `ü`), se recomienda activar UTF-8 en consola: `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`.

### 3.1 Traducir una pregunta (con o sin modo traza)

```powershell
.\build\axios.exe traducir "¿Cuándo vendrán ustedes?"
.\build\axios.exe traducir "¿Cuándo vendrán ustedes?" --traza
.\build\axios.exe traducir "Antes ellos visitaron nuestro mundo." --evidencia directo --traza
```

- Ejecuta las **8 fases obligatorias** en cadena.
- Registra en SQLite la pregunta, las correcciones aplicadas, la representación intermedia, las traducciones validadas/retenidas y las **8 trazas** en la tabla `trazas`.
- Con `--traza`, muestra la salida paso a paso de cada una de las 8 fases.

### 3.2 Cargar señales y correcciones dinámicamente (sin recompilar)

```powershell
.\build\axios.exe cargar ../senales_semana2.txt
```

- Procesa registros `SENAL|dia|voz|transcripcion|salida` y `CORRECCION|lengua|palabra|significado_anterior|significado_nuevo`.
- Crea una nueva versión en `versiones_conocimiento` con marca temporal (`creada_en`) preservando todo el historial previo.
- Al aplicar `CORRECCION|kethari|teka|tierra|territorio reclamado`, separa el concepto de `teka` en Kethari sin alterar `mak` = *tierra* en Ozh.

### 3.3 Consultar una palabra (actual o histórica por fecha)

```powershell
.\build\axios.exe palabra teka
.\build\axios.exe palabra teka en 2026-11-29
.\build\axios.exe palabra mak
```

- Muestra el concepto, las equivalencias en español, Kethari y Ozh, las fuentes y el historial completo de cambios registrados en `correcciones_lexicas`.
- Al indicar `en <fecha>` (`YYYY-MM-DD` o `YYYY-MM-DD HH:MM:SS`), responde exactamente qué significaba la palabra en esa fecha.

### 3.4 Consultar el historial de traducciones

```powershell
.\build\axios.exe historial
.\build\axios.exe historial desde 2026-11-29
```

- Lista cada pregunta procesada con fecha UTC, versión del conocimiento usada, correcciones aplicadas, traducciones Kethari/Ozh y resultado de validación.

### 3.5 Retrotraducir desde Kethari u Ozh (funcionalidad adicional)

```powershell
.\build\axios.exe retrotraducir kethari "an dahl thal" --bd BD/BaseAxios_verificada.db --traza
.\build\axios.exe retrotraducir ozh "lom mar ʔen naʔ" --bd BD/BaseAxios_verificada.db --traza
.\build\axios.exe retrotraducir kethari "ra-sel kumesh vinok" --version motor-1 --bd BD/BaseAxios_verificada.db
```

El módulo `retrotraduccion.nim` reutiliza los validadores de destino, las equivalencias léxicas de la versión de SQLite y la morfología española. Presenta interpretaciones estructuradas y, cuando dispone de información suficiente, oraciones posibles en español (por ejemplo, «Yo quiero agua.»). Con `--traza` muestra las glosas de las palabras reconocidas. Una entrada no válida se retiene con su motivo.

La reconstrucción es orientativa: no recupera necesariamente la oración original literal. El pasado, los conceptos con varios equivalentes, el número no marcado en Ozh y las posesiones o interrogativos ambiguos pueden generar alternativas o únicamente lecturas estructuradas. La retrotraducción es una operación de consulta; no sustituye el registro de preguntas de la orden `traducir`.

---

## Cambios de la revisión final

- **Conservación de información:** se retienen las entradas con un clítico y un objeto nominal simultáneos cuando la representación no permite expresar ambos.
- **Correcciones automáticas:** las equivalencias únicas y las sugerencias explícitamente autorizadas por reglas `sintaxis.corrector.auto.*` de SQLite se distinguen de las sugerencias sin autorización. La distancia de Levenshtein no basta para aplicar un reemplazo.
- **Reglas de generación:** las políticas de clusividad, orden gramatical, posición del poseedor y número, y evidencialidad predeterminada consultan SQLite. La ausencia de una regla requerida debe impedir una generación que dependa de ella.
- **Validación semántica:** el módulo `validador_semantico.nim` contrasta los tokens reconocidos con la representación intermedia. Incluye comprobaciones de predicado, tiempo, negación, entidades, interrogativos, posesión, cantidades, plural Kethari, clusividad y evidencialidad Ozh. Una discrepancia debe bloquear la aprobación.
- **Alcance:** estas comprobaciones no demuestran equivalencia semántica universal. El motor está limitado al vocabulario, las construcciones documentadas y los rasgos que cada lengua puede representar. No se garantiza la conservación de todas las preposiciones ni la reconstrucción inequívoca de todos los roles.

---

## 4. Ejecución de Pruebas Automáticas

Desde la carpeta `axios/` (sobre la base `BD/BaseAxios_verificada.db` limpia):

```powershell
# Suite de 38 pares bilingües + validación léxica, sintáctica y semántica
nim c -r tests/casos_esperados.nim BD/BaseAxios_verificada.db

# Pruebas adicionales de significado y retrotraducción
nim c -r tests/prueba_semantica.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_retrotraduccion.nim BD/BaseAxios_verificada.db

# Suite integral (fases de entrada, 38 pares, retenciones, rechazo Round-Trip y carga dinámica semana 2 en copia temporal)
nim c -r tests/prueba_integracion.nim BD/BaseAxios_verificada.db

# Suites unitarias adicionales
nim c -r tests/prueba_lexico.nim
nim c -r tests/prueba_levenshtein.nim
nim c -r tests/prueba_numeros.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_composicion.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_numeros_texto.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_corrector.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_morfologia.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_morfologia_irregular.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_perifrasis.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_sintaxis.nim BD/BaseAxios_verificada.db
nim c -r tests/prueba_generadores.nim BD/BaseAxios_verificada.db
```

Para `tests/prueba_correcciones.nim`, usar una copia temporal de la base para mantener `BaseAxios_verificada.db` limpia.

---

## Evidencias de revisión

Los objetivos de la revisión son 38 pares bilingües, 8 pruebas de predicado y 92 comprobaciones de retrotraducción (76 de reconocimiento y 16 específicas). Los totales obtenidos deben comprobarse en la salida de la ejecución; estos objetivos no constituyen un certificado de aprobación. Usar `PRAGMA integrity_check;` y `PRAGMA foreign_key_check;` para comprobar SQLite.

---

## Documentación adicional

- **Bitácora de decisiones:** [docs/BITACORA.MD](docs/BITACORA.MD) (`D001`–`D022`)
- **Gramática BNF formal:** [docs/GRAMATICA_BNF.md](docs/GRAMATICA_BNF.md)
- **Memoria técnica completa:** [docs/MEMORIA.md](docs/MEMORIA.md)
