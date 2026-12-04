# Proyecto Axios — Traductor Español → Kethari y Ozh

Compilador-traductor con interfaz de línea de comandos y aplicación gráfica de escritorio desarrollado en **Nim** con base de conocimiento versionada en **SQLite**, diseñado para traducir preguntas y afirmaciones en español a las lenguas **Kethari** (SOV, base 6) y **Ozh** (VSO, base 10), procurando respetar las tres condiciones de Axios: ninguna pregunta se pierde, ninguna traducción se aprueba sin validación *Round-Trip* independiente y ninguna palabra se inventa.

Funciona **100 % local y sin conexión**, usando la biblioteca estándar de Nim (`std/*`), `db_connector/db_sqlite` y la API nativa Win32 para la interfaz gráfica, sin librerías de NLP, generadores de parsers ni APIs externas.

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
└── axios/
    ├── BD/
    │   ├── inicializar.sql
    │   ├── esquema/       # Tablas, metadatos y categorías
    │   ├── cargas/        # Carga inicial y finalización
    │   ├── lexico/        # Vocabulario
    │   ├── reglas/        # Reglas versionadas
    │   ├── fuentes/       # Manual original
    │   ├── datos/         # BaseAxios_verificada.db
    │   └── pruebas/       # Bases locales de pruebas
    ├── src/
    │   ├── axios.nim      # Punto de entrada CLI
    │   ├── entrada/       # Fases 1–4
    │   ├── sintaxis/      # Fases 5–6
    │   ├── generacion/    # Fase 7
    │   ├── validacion/    # Fase 8
    │   ├── persistencia/  # SQLite y carga dinámica
    │   ├── retrotraduccion/
    │   └── interfaz/
    │       ├── ventana_principal.nim
    │       ├── estilos.nim
    │       ├── controlador.nim
    │       └── vistas/    # Cinco operaciones gráficas
    ├── tests/
    │   ├── unitarias/
    │   ├── integracion/
    │   └── persistencia/
    ├── docs/
    ├── build/             # Generado localmente
    ├── respaldos/         # Local, no versionado
    ├── scripts/           # Utilidades locales, si existen
    ├── nim.cfg
    └── README.md
```

---

## 1. Inicialización de la Base de Datos SQLite

Desde la raíz del proyecto `axios/`, para crear una base nueva (no se debe borrar una base con historial):

```powershell
cd BD
New-Item -ItemType Directory -Force datos
if (Test-Path datos/BaseAxios_verificada.db) {
    throw "La base ya existe. Conserva el historial y usa otro nombre para una inicialización nueva."
}
sqlite3 -bail datos/BaseAxios_verificada.db ".read inicializar.sql"
if ($LASTEXITCODE -ne 0) { throw "Falló la inicialización" }
```

Verificación obligatoria de integridad:

```powershell
sqlite3 datos/BaseAxios_verificada.db "PRAGMA integrity_check; PRAGMA foreign_key_check;"
```

Salida esperada: `ok` y ninguna fila de error en claves foráneas. La cadena prevista para la entrega contiene 9 versiones (`inicial-1` → `normalizacion-1` → `numeros-1` → `morfologia-1` → `morfologia-2` → `morfologia-3` → `motor-1` → `motor-2` → `motor-3`).

Antes de inicializar, verificar que `BD/inicializar.sql` incluya al final, después de `motor_v1.sql`, las siguientes líneas (las rutas son relativas a `BD/`):

```sql
.read reglas/motor_v2.sql
.read reglas/motor_v3.sql
```

No volver a ejecutar las migraciones sobre una base que ya contenga sus versiones. Para una base existente con historial, comprobar su versión, hacer un respaldo SQLite mediante `.backup` y aplicar solo las migraciones faltantes en una copia; validar la copia antes de actualizar la base principal. La cadena de nueve versiones se verificó en la base de pruebas; la inicialización limpia y la actualización de la base principal todavía se deben confirmar.

```powershell
sqlite3 datos/BaseAxios_verificada.db "SELECT id, nombre, version_padre_id FROM versiones_conocimiento ORDER BY id;"
```

---

## 2. Compilación de la CLI y la interfaz gráfica (Windows)

Regresa a la raíz `axios/` (`cd ..` si estás en `BD/`):

```powershell
New-Item -ItemType Directory -Force -Path build
nim c -d:release --out:build/axios.exe src/axios.nim
nim c -d:release --app:gui --out:build/axios_gui.exe src/interfaz/ventana_principal.nim
```

El motor queda en `build/axios.exe` y la interfaz en `build/axios_gui.exe`. Mantener ambos en la misma carpeta. La interfaz gráfica es específica de Windows; cerrar la aplicación antes de recompilarla.

```powershell
.\build\axios_gui.exe
```

El controlador invoca la CLI local y recupera su salida Unicode. La base predeterminada es `BD/datos/BaseAxios_verificada.db`; las vistas permiten seleccionar otra base. Las operaciones son síncronas.

| Vista | Operación |
|---|---|
| Traductor | Entrada en español, evidencialidad, resultados Kethari/Ozh y traza |
| Retrotraductor | Selección de idioma, lecturas y frases posibles en español |
| Historial | Consultas con filtro por fecha |
| Diccionario | Equivalencias y fuentes, con fecha opcional |
| Cargar conocimiento | Archivo de señales/correcciones, fecha y confirmación |

Para probar una carga, usar una copia de SQLite, no la base principal. No se requiere una API ni un servidor web.

---

## 3. Uso de la Interfaz de Línea de Comandos (CLI)

Todas las órdenes usan por defecto `BD/datos/BaseAxios_verificada.db` (se puede indicar otra base con `--bd <ruta>`). En PowerShell, para visualizar correctamente los caracteres Unicode de Ozh (`ʔ`, `ü`), se recomienda activar UTF-8 en consola: `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`.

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
.\build\axios.exe retrotraducir kethari "an dahl thal" --bd BD/datos/BaseAxios_verificada.db --traza
.\build\axios.exe retrotraducir ozh "lom mar ʔen naʔ" --bd BD/datos/BaseAxios_verificada.db --traza
.\build\axios.exe retrotraducir kethari "ra-sel kumesh vinok" --version motor-1 --bd BD/datos/BaseAxios_verificada.db
```

El módulo `retrotraduccion.nim` reutiliza los validadores de destino, las equivalencias léxicas de la versión de SQLite y la morfología española. Presenta interpretaciones estructuradas y, cuando dispone de información suficiente, oraciones posibles en español (por ejemplo, «Yo quiero agua.»). Con `--traza` muestra las glosas de las palabras reconocidas. Una entrada no válida se retiene con su motivo.

La reconstrucción es orientativa: no recupera necesariamente la oración original literal. El pasado, los conceptos con varios equivalentes, el número no marcado en Ozh y las posesiones o interrogativos ambiguos pueden generar alternativas o únicamente lecturas estructuradas. La retrotraducción es una operación de consulta; no sustituye el registro de preguntas de la orden `traducir`.

---

## Cambios de la revisión final

- **Conservación de información:** se retienen las entradas con un clítico y un objeto nominal simultáneos cuando la representación no permite expresar ambos.
- **Correcciones automáticas:** las equivalencias únicas y las sugerencias explícitamente autorizadas por reglas `sintaxis.corrector.auto.*` de SQLite se distinguen de las sugerencias sin autorización. La distancia de Levenshtein no basta para aplicar un reemplazo. `motor-2` añade corrección conservadora de duplicaciones contiguas (`aguua` → `agua`, `llegann` → `llegan`) con candidato único, distancia positiva dentro del límite y ausencia de interpretación morfológica. Los umbrales y activación se consultan desde SQLite.
- **Interrogativos preposicionales:** «¿En qué planeta están?» se retiene conservando el sujeto tácito plural, sin confundir `planeta` con el sujeto.
- **Retrotraducción configurable:** `motor-3` incorpora `sintaxis.retro.*` para plural, concordancia, cantidad y tiempos agrupados. Las versiones `motor-1` y `motor-2` conservan valores históricos de respaldo.
- **Reglas de generación:** las políticas de clusividad, orden gramatical, posición del poseedor y número, y evidencialidad predeterminada consultan SQLite. La ausencia de una regla requerida debe impedir una generación que dependa de ella.
- **Validación semántica:** el módulo `validador_semantico.nim` contrasta los tokens reconocidos con la representación intermedia. Incluye comprobaciones de predicado, tiempo, negación, entidades, interrogativos, posesión, cantidades, plural Kethari, clusividad y evidencialidad Ozh. Una discrepancia debe bloquear la aprobación.
- **Alcance:** estas comprobaciones no demuestran equivalencia semántica universal. El motor está limitado al vocabulario, las construcciones documentadas y los rasgos que cada lengua puede representar. No se garantiza la conservación de todas las preposiciones ni la reconstrucción inequívoca de todos los roles.

---

## 4. Ejecución de Pruebas Automáticas

Desde la carpeta `axios/`, crear una base de pruebas nueva (no ejecutar sobre el historial principal):

```powershell
cd BD
New-Item -ItemType Directory -Force pruebas
if (Test-Path pruebas/BaseAxios_regresion.db) { throw "Usa otro nombre para una base nueva" }
sqlite3 -bail pruebas/BaseAxios_regresion.db ".read inicializar.sql"
if ($LASTEXITCODE -ne 0) { throw "Falló la inicialización de pruebas" }
sqlite3 pruebas/BaseAxios_regresion.db "SELECT id, nombre FROM versiones_conocimiento ORDER BY id;"
cd ..
```

```powershell
# Suite de 38 pares bilingües + validación léxica, sintáctica y semántica
nim c -r tests/integracion/casos_esperados.nim BD/pruebas/BaseAxios_regresion.db motor-3

# Pruebas adicionales de significado y retrotraducción
nim c -r tests/integracion/prueba_semantica.nim BD/pruebas/BaseAxios_regresion.db motor-3
nim c -r tests/integracion/prueba_retrotraduccion.nim BD/pruebas/BaseAxios_regresion.db motor-3

# Nuevas pruebas de regresión (usar solo una base de pruebas)
nim c -r tests/integracion/prueba_regresion_motor.nim BD/pruebas/BaseAxios_regresion.db

# Compatibilidad histórica
.\build\casos_esperados.exe BD/pruebas/BaseAxios_regresion.db motor-1
.\build\casos_esperados.exe BD/pruebas/BaseAxios_regresion.db motor-2
.\build\prueba_retrotraduccion.exe BD/pruebas/BaseAxios_regresion.db motor-1
.\build\prueba_retrotraduccion.exe BD/pruebas/BaseAxios_regresion.db motor-2

# Suite integral (fases de entrada, 38 pares, retenciones, rechazo Round-Trip y carga dinámica semana 2 en copia temporal)
nim c -r tests/integracion/prueba_integracion.nim BD/pruebas/BaseAxios_regresion.db

# Suites unitarias adicionales
nim c -r tests/unitarias/prueba_lexico.nim
nim c -r tests/unitarias/prueba_levenshtein.nim
nim c -r tests/unitarias/prueba_numeros.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_composicion.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_numeros_texto.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_corrector.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_morfologia.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_morfologia_irregular.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_perifrasis.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/unitarias/prueba_sintaxis.nim BD/pruebas/BaseAxios_regresion.db
nim c -r tests/integracion/prueba_generadores.nim BD/pruebas/BaseAxios_regresion.db
```

Las pruebas de persistencia son `prueba_bd.nim`, `prueba_registro.nim` y `prueba_correcciones.nim`. Usar copias temporales y proporcionar entradas no vacías cuando se soliciten. La suite integral conserva pruebas históricas; no reemplaza la ejecución explícita contra `motor-3`. Verificar también la ubicación de `senales_semana2.txt` requerida por la prueba de carga dinámica.

En total hay 19 archivos de pruebas (10 unitarias, 6 de integración y 3 de persistencia). Los conteos de pares, comprobaciones y archivos de prueba no representan la misma unidad.

---

## Evidencias de revisión

Resultados observados el 4 de diciembre de 2026:

| Comprobación | Resultado |
|---|---|
| 38 pares bilingües con motor-1 | 38/38 |
| Validación semántica con motor-3 | 8/8 |
| Retrotraducción motor-1 | 92/92 |
| Retrotraducción motor-2 | 92/92 |
| Retrotraducción motor-3 | 92/92 |
| Regresión de las correcciones recientes con motor-3 | 8/8 |
| Integridad de la base de pruebas motor-3 | `ok`; sin violaciones de claves foráneas |

Las ocho pruebas nuevas comprueban las correcciones de `aguua` y `llegann`, la protección de `tiene`, la retención de clíticos e interrogativos preposicionales y tres cambios de configuración desde SQLite. Las modificaciones experimentales se revierten mediante `ROLLBACK`.

La regresión definitiva de todas las suites sobre una base recién inicializada, la ejecución explícita de los 38 pares con motor-2 y motor-3, la actualización de la base principal y la verificación final de la interfaz deben confirmarse antes de la entrega.

---

## Documentación adicional

- **Bitácora de decisiones:** [BITACORA.MD](BITACORA.MD) (`D001`–`D036`)
- **Gramática BNF formal:** [GRAMATICA_BNF.md](GRAMATICA_BNF.md)
- **Memoria técnica completa:** [MEMORIA.md](MEMORIA.md)
