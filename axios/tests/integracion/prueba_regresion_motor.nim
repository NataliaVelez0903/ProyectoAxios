import std/[os, strutils]
import db_connector/db_sqlite
import base_datos
import registro_correcciones
import datos_destino
import representacion_intermedia
import sintactico
import generador_kethari
import generador_ozh
import validador_kethari
import validador_ozh
import retrotraduccion


proc main() =

  let ruta =
    if paramCount() > 0:
      paramStr(1)
    else:
      "BD/pruebas/BaseAxios_motor3.db"

  let db = abrirBase(ruta)
  defer: cerrarBase(db)

  let versionId = obtenerVersion(db, "motor-3")

  let rNum = cargarReglasNumericas(db, versionId)
  let rMorf = cargarReglasMorfologicas(db, versionId)

  let palabras = cargarVocabularioEspanol(db, versionId)
  let verbos = cargarVerbosEspanol(db, versionId)
  let sustantivos = cargarSustantivosEspanol(db, versionId)

  let ctx = cargarContexto(db, versionId)

  let genK = cargarGenerador(db, versionId, "kethari")
  let genO = cargarGenerador(db, versionId, "ozh")

  let valK = cargarValidadorKethari(db, versionId)
  let valO = cargarValidadorOzh(db, versionId)

  var aprobados = 0

  # Recuperar nuevamente las reglas en cada analisis.
  # Esto permite comprobar modificaciones dinamicas.

  template analizar(frase: string): untyped =

    analizarYCorregir(
      frase,
      palabras,
      cargarReglasNormalizacion(db, versionId),
      rNum,
      rMorf,
      cargarReglasSintaxis(db, versionId),
      verbos,
      sustantivos
    )

  template comprobarSinSalida(sin: untyped) =

    doAssert sin.estado != ceValido

    let k = generarKethari(genK, sin.ri)
    let o = generarOzh(genO, sin.ri)

    doAssert k.estado != ceValido
    doAssert o.estado != ceValido

    doAssert k.texto.len == 0
    doAssert o.texto.len == 0

  echo "=== PRUEBAS DE REGRESION MOTOR-3 ==="
  echo ""


  # ==========================================================
  # 1. CORRECCION GENERAL DE AGUUA
  # ==========================================================

  block:

    let flujo = analizar("¿Quieres aguua?")

    doAssert flujo.correcciones.correcciones.len == 1

    let correccion = flujo.correcciones.correcciones[0]

    doAssert correccion.original == "aguua"
    doAssert correccion.reemplazo == "agua"
    doAssert correccion.distancia == 1

    let sin = parseOracion(ctx, flujo.final)

    doAssert sin.estado == ceValido

    let k = generarKethari(genK, sin.ri)
    let o = generarOzh(genO, sin.ri)

    doAssert k.estado == ceValido
    doAssert o.estado == ceValido

    doAssert k.texto == "ul dahl thal ka"
    doAssert o.texto == "ʔalom mar sha naʔ"

    doAssert validarKethari(valK, k.texto).valido
    doAssert validarOzh(valO, o.texto).valido

    inc aprobados

    echo "[OK] Correccion automatica de aguua"


  # ==========================================================
  # 2. CORRECCION GENERAL DE LLEGANN
  # ==========================================================

  block:

    let flujo = analizar("¿Cuántas naves llegann?")

    doAssert flujo.correcciones.correcciones.len == 1

    let correccion = flujo.correcciones.correcciones[0]

    doAssert correccion.original == "llegann"
    doAssert correccion.reemplazo == "llegan"
    doAssert correccion.distancia == 1

    let sin = parseOracion(ctx, flujo.final)

    doAssert sin.estado == ceValido
    doAssert sin.ri.sujeto.numero == ngPlural
    doAssert sin.ri.verbo.tiempo == tgPresente

    let k = generarKethari(genK, sin.ri)
    let o = generarOzh(genO, sin.ri)

    doAssert k.estado == ceValido
    doAssert o.estado == ceValido

    doAssert k.texto == "kai kumesh vin ka"
    doAssert o.texto == "ʔasur mar gor wak"

    doAssert validarKethari(valK, k.texto).valido
    doAssert validarOzh(valO, o.texto).valido

    inc aprobados

    echo "[OK] Correccion automatica de llegann"


  # ==========================================================
  # 3. PROTECCION CONTRA SUSTITUCIONES INCORRECTAS
  # ==========================================================

  block:

    let flujo = analizar("¿Tiene agua?")

    doAssert flujo.correcciones.correcciones.len == 0
    doAssert "tiene" in flujo.final.normalizado
    doAssert "viene" notin flujo.final.normalizado

    let sin = parseOracion(ctx, flujo.final)

    comprobarSinSalida(sin)

    inc aprobados

    echo "[OK] Tiene no se sustituye por viene"


  # ==========================================================
  # 4. RETENCION POR CLITICO NO REPRESENTABLE
  # ==========================================================

  block:

    let flujo = analizar("¿Nos envían mensajes?")

    doAssert flujo.correcciones.correcciones.len == 0
    doAssert "nos" in flujo.final.normalizado

    let sin = parseOracion(ctx, flujo.final)

    doAssert sin.estado == ceRetendido

    doAssert "clitico nos" in
      sin.ri.motivosRetencion.join(" ")

    doAssert sin.ri.objeto.concepto == "mensaje"
    doAssert sin.ri.objeto.numero == ngPlural

    comprobarSinSalida(sin)

    inc aprobados

    echo "[OK] Retencion sin perdida silenciosa del clitico"


  # ==========================================================
  # 5. INTERROGATIVO PREPOSICIONAL
  # ==========================================================

  block:

    let flujo = analizar("¿En qué planeta están?")

    let sin = parseOracion(ctx, flujo.final)

    doAssert sin.estado == ceRetendido

    doAssert sin.ri.sujeto.concepto == "ellos_ellas"
    doAssert sin.ri.sujeto.numero == ngPlural
    doAssert sin.ri.verbo.numero == ngPlural

    doAssert "Complemento interrogativo preposicional" in
      sin.ri.motivosRetencion.join(" ")

    comprobarSinSalida(sin)

    inc aprobados

    echo "[OK] Retencion del interrogativo preposicional"


  # ==========================================================
  # 6. ACTIVACION Y DESACTIVACION DESDE SQLITE
  # ==========================================================

  block:

    db.exec(sql"BEGIN IMMEDIATE")

    defer:
      db.exec(sql"ROLLBACK")

    let filas = db.execAffectedRows(sql"""
      UPDATE reglas
      SET valor = '0'
      WHERE version_id = ?
        AND idioma = 'es'
        AND clave = 'sintaxis.corrector.duplicacion.automatico'
    """, versionId)

    doAssert filas == 1

    let desactivado = analizar("¿Quieres aguua?")

    doAssert desactivado.correcciones.correcciones.len == 0

    let sin = parseOracion(ctx, desactivado.final)

    comprobarSinSalida(sin)

    let reactivadas = db.execAffectedRows(sql"""
      UPDATE reglas
      SET valor = '1'
      WHERE version_id = ?
        AND idioma = 'es'
        AND clave = 'sintaxis.corrector.duplicacion.automatico'
    """, versionId)

    doAssert reactivadas == 1

    let activado = analizar("¿Quieres aguua?")

    doAssert activado.correcciones.correcciones.len == 1

    doAssert activado.correcciones.correcciones[0].reemplazo ==
      "agua"

    doAssert parseOracion(ctx, activado.final).estado ==
      ceValido

    inc aprobados

    echo "[OK] Activacion dinamica del corrector"


  # ==========================================================
  # 7. UMBRALES DINAMICOS DE LEVENSHTEIN
  # ==========================================================

  block:

    db.exec(sql"BEGIN IMMEDIATE")

    defer:
      db.exec(sql"ROLLBACK")

    let filas = db.execAffectedRows(sql"""
      UPDATE reglas
      SET valor = '0'
      WHERE version_id = ?
        AND idioma = 'es'
        AND clave IN (
          'normalizacion.corrector.distancia_basica',
          'normalizacion.corrector.distancia_extendida'
        )
    """, versionId)

    doAssert filas == 2

    let flujo = analizar("¿Quieres aguua?")

    doAssert flujo.correcciones.correcciones.len == 0

    let sin = parseOracion(ctx, flujo.final)

    comprobarSinSalida(sin)

    inc aprobados

    echo "[OK] Umbrales de Levenshtein configurables"


  # ==========================================================
  # 8. REGLAS DINAMICAS DE RETROTRADUCCION
  # ==========================================================

  block:

    let original = retroKethari(
      db,
      versionId,
      "ra-sel kumesh vinok"
    )

    doAssert original.valido

    doAssert " llegaron" in original.oraciones.join(" ")
    doAssert " llegaban" in original.oraciones.join(" ")

    db.exec(sql"BEGIN IMMEDIATE")

    defer:
      db.exec(sql"ROLLBACK")

    let filas = db.execAffectedRows(sql"""
      UPDATE reglas
      SET valor = 'preterito'
      WHERE version_id = ?
        AND idioma = 'es'
        AND clave = 'sintaxis.retro.tiempo.pasado'
    """, versionId)

    doAssert filas == 1

    let modificado = retroKethari(
      db,
      versionId,
      "ra-sel kumesh vinok"
    )

    doAssert modificado.valido

    doAssert " llegaron" in modificado.oraciones.join(" ")
    doAssert " llegaban" notin modificado.oraciones.join(" ")

    inc aprobados

    echo "[OK] Retrotraduccion configurable desde SQLite"


  echo ""
  echo "Pruebas de regresion: ", aprobados, " de 8 OK"

  doAssert aprobados == 8


when isMainModule:
  main()