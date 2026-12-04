import std/[os, strutils, unicode]
import db_connector/db_sqlite
import base_datos
import normalizador

type
  TipoRegistroArchivo* = enum
    trSenal
    trCorreccion

  RegistroSenal* = object
    linea*: int
    dia*: int
    voz*: string
    transcripcion*: string
    salidaDecodificador*: string

  RegistroCorreccion* = object
    linea*: int
    lengua*: string
    palabra*: string
    significadoAnterior*: string
    significadoNuevo*: string

  ResultadoCarga* = object
    cargaId*: int64
    rutaResuelta*: string
    versionId*: string
    versionNombre*: string
    versionFecha*: string
    senalesProcesadas*: int
    senalesNuevas*: int
    correccionesAplicadas*: int
    detalle*: string


proc resolverRutaArchivo*(rutaSolicitada: string): string =
  if fileExists(rutaSolicitada):
    return rutaSolicitada
  let enPadre = parentDir(getCurrentDir()) / rutaSolicitada
  if fileExists(enPadre):
    return enPadre
  let soloNombrePadre = parentDir(getCurrentDir()) / extractFilename(rutaSolicitada)
  if fileExists(soloNombrePadre):
    return soloNombrePadre
  result = ""


proc normalizarVoz(voz: string): string =
  case unicode.toLower(voz.strip())
  of "kethari": "Kethari"
  of "ozh": "Ozh"
  of "desconocida": "Desconocida"
  else: ""


proc crearClaveConcepto(
  texto: string,
  reglasNorm: openArray[tuple[clave, valor: string]]
): string =
  let base = crearClaveTolerante(texto, reglasNorm)
  var piezas: seq[string] = @[]
  var actual = ""
  for r in base.toRunes():
    if r.isAlpha or (int(r) >= ord('0') and int(r) <= ord('9')):
      actual.add($r)
    else:
      if actual.len > 0:
        piezas.add(actual)
        actual = ""
  if actual.len > 0:
    piezas.add(actual)
  result = piezas.join("_")


proc parsearArchivoConocimiento*(
  contenido: string
): tuple[
  senales: seq[RegistroSenal],
  correcciones: seq[RegistroCorreccion],
  errores: seq[string]
] =
  var numLinea = 0
  for lineaCruda in contenido.splitLines():
    inc numLinea
    let linea = lineaCruda.strip()
    if linea.len == 0 or linea.startsWith("#"):
      continue

    let partes = linea.split('|')
    if partes.len == 0:
      continue

    let tipo = partes[0].strip().toUpperAscii()
    case tipo
    of "SENAL":
      if partes.len != 5:
        result.errores.add("Linea " & $numLinea & ": SENAL requiere 5 campos separados por '|'")
        continue
      var dia = 0
      try:
        dia = parseInt(partes[1].strip())
      except ValueError:
        result.errores.add("Linea " & $numLinea & ": dia invalido '" & partes[1].strip() & "'")
        continue
      if dia < 1:
        result.errores.add("Linea " & $numLinea & ": dia debe ser >= 1")
        continue
      let vozNorm = normalizarVoz(partes[2])
      if vozNorm.len == 0:
        result.errores.add("Linea " & $numLinea & ": voz invalida '" & partes[2].strip() & "'")
        continue
      result.senales.add(RegistroSenal(
        linea: numLinea,
        dia: dia,
        voz: vozNorm,
        transcripcion: partes[3].strip(),
        salidaDecodificador: partes[4].strip()
      ))

    of "CORRECCION":
      if partes.len != 5:
        result.errores.add("Linea " & $numLinea & ": CORRECCION requiere 5 campos separados por '|'")
        continue
      let lengua = unicode.toLower(partes[1].strip())
      if lengua notin ["kethari", "ozh", "es"]:
        result.errores.add("Linea " & $numLinea & ": lengua invalida '" & lengua & "'")
        continue
      let palabra = partes[2].strip()
      let ant = partes[3].strip()
      let nuevo = partes[4].strip()
      if palabra.len == 0 or ant.len == 0 or nuevo.len == 0:
        result.errores.add("Linea " & $numLinea & ": campos vacios en CORRECCION")
        continue
      result.correcciones.add(RegistroCorreccion(
        linea: numLinea,
        lengua: lengua,
        palabra: palabra,
        significadoAnterior: ant,
        significadoNuevo: nuevo
      ))

    else:
      result.errores.add("Linea " & $numLinea & ": tipo de registro no reconocido '" & tipo & "'")


proc clonarVersionConocimiento(db: DbConn, origenId, destinoId: string) =
  # 1. Entradas lexicas
  db.exec(sql"""
    INSERT INTO entradas_lexicas (
      concepto_id, version_id, fuente_id, idioma, forma, estado, notas
    )
    SELECT
      e.concepto_id, ?, e.fuente_id, e.idioma, e.forma, e.estado, e.notas
    FROM entradas_lexicas AS e
    WHERE e.version_id = ?
  """, destinoId, origenId)

  # 2. Categorias gramaticales de entradas
  db.exec(sql"""
    INSERT INTO entradas_categorias (entrada_id, categoria_id)
    SELECT nueva.id, ec.categoria_id
    FROM entradas_categorias AS ec
    JOIN entradas_lexicas AS anterior ON anterior.id = ec.entrada_id
    JOIN entradas_lexicas AS nueva
      ON nueva.version_id = ?
     AND nueva.concepto_id = anterior.concepto_id
     AND nueva.idioma = anterior.idioma
     AND nueva.forma = anterior.forma
    WHERE anterior.version_id = ?
  """, destinoId, origenId)

  # 3. Sistemas de numeracion y digitos
  db.exec(sql"""
    INSERT INTO sistemas_numeracion (
      idioma, version_id, base, separador, fundamento, fuente_id
    )
    SELECT s.idioma, ?, s.base, s.separador, s.fundamento, s.fuente_id
    FROM sistemas_numeracion AS s
    WHERE s.version_id = ?
  """, destinoId, origenId)

  db.exec(sql"""
    INSERT INTO digitos (sistema_id, valor, forma, fuente_id)
    SELECT nuevo.id, d.valor, d.forma, d.fuente_id
    FROM digitos AS d
    JOIN sistemas_numeracion AS anterior ON anterior.id = d.sistema_id
    JOIN sistemas_numeracion AS nuevo
      ON nuevo.version_id = ?
     AND nuevo.idioma = anterior.idioma
    WHERE anterior.version_id = ?
  """, destinoId, origenId)

  # 4. Reglas
  db.exec(sql"""
    INSERT INTO reglas (
      version_id, idioma, clave, valor, fuente_id, estado, fundamento
    )
    SELECT ?, r.idioma, r.clave, r.valor, r.fuente_id, r.estado, r.fundamento
    FROM reglas AS r
    WHERE r.version_id = ?
  """, destinoId, origenId)

  # 5. Fuentes vinculadas
  db.exec(sql"""
    INSERT INTO versiones_fuentes (version_id, fuente_id)
    SELECT ?, vf.fuente_id
    FROM versiones_fuentes AS vf
    WHERE vf.version_id = ?
  """, destinoId, origenId)


proc cargarArchivoConocimiento*(
  db: DbConn,
  rutaArchivo: string,
  fechaExplicita: string = ""
): ResultadoCarga =
  let rutaResuelta = resolverRutaArchivo(rutaArchivo)
  if rutaResuelta.len == 0:
    discard db.insertID(
      sql"""
        INSERT INTO cargas (archivo, contenido_original, estado, detalle)
        VALUES (?, '', 'rechazada', ?)
      """,
      rutaArchivo,
      "Archivo no encontrado: " & rutaArchivo
    )
    raise newException(IOError, "No se encontro el archivo: " & rutaArchivo)

  let contenido = readFile(rutaResuelta)
  let nombreBase = extractFilename(rutaResuelta)
  let parsed = parsearArchivoConocimiento(contenido)

  if parsed.errores.len > 0:
    let errMsg = parsed.errores.join("; ")
    discard db.insertID(
      sql"""
        INSERT INTO cargas (archivo, contenido_original, estado, detalle)
        VALUES (?, ?, 'rechazada', ?)
      """,
      nombreBase,
      contenido,
      errMsg
    )
    raise newException(ValueError, "Archivo invalido: " & errMsg)

  if parsed.senales.len == 0 and parsed.correcciones.len == 0:
    discard db.insertID(
      sql"""
        INSERT INTO cargas (archivo, contenido_original, estado, detalle)
        VALUES (?, ?, 'rechazada', 'Archivo sin registros SENAL ni CORRECCION')
      """,
      nombreBase,
      contenido
    )
    raise newException(ValueError, "El archivo no contiene registros SENAL ni CORRECCION")

  let origen = obtenerVersionActual(db)
  let reglasNorm = cargarReglasNormalizacion(db, origen.id)

  db.exec(sql"BEGIN IMMEDIATE")
  try:
    let cargaId = db.insertID(
      sql"""
        INSERT INTO cargas (archivo, contenido_original, estado, detalle)
        VALUES (?, ?, 'pendiente', '')
      """,
      nombreBase,
      contenido
    )

    let slug = splitFile(nombreBase).name
    let nombreVersion = "carga-" & $cargaId & "-" & slug
    let descVersion =
      "Carga dinamica de " & nombreBase & " (" &
      $parsed.senales.len & " senales, " &
      $parsed.correcciones.len & " correcciones)."

    let destinoIdInt =
      if fechaExplicita.strip().len > 0:
        db.insertID(
          sql"""
            INSERT INTO versiones_conocimiento (nombre, descripcion, creada_en, version_padre_id)
            VALUES (?, ?, ?, ?)
          """,
          nombreVersion,
          descVersion,
          fechaExplicita.strip().replace("T", " "),
          origen.id
        )
      else:
        db.insertID(
          sql"""
            INSERT INTO versiones_conocimiento (nombre, descripcion, version_padre_id)
            VALUES (?, ?, ?)
          """,
          nombreVersion,
          descVersion,
          origen.id
        )
    let destinoId = $destinoIdInt

    # Clonar snapshot completo desde la version anterior (preservando el historial inmutable).
    clonarVersionConocimiento(db, origen.id, destinoId)

    # 1. Incorporar senales.
    var senalesNuevas = 0
    for s in parsed.senales:
      let transEfectiva =
        if s.transcripcion.len > 0: s.transcripcion
        else: "(sin transcripción)"

      let existenteId = db.getValue(
        sql"""
          SELECT id
          FROM fuentes
          WHERE tipo = 'senal'
            AND dia = ?
            AND lower(voz) = lower(?)
            AND contenido_original = ?
          LIMIT 1
        """,
        s.dia,
        s.voz,
        transEfectiva
      )

      var fuenteId: string
      if existenteId.len > 0:
        fuenteId = existenteId
      else:
        let nuevoId = db.insertID(
          sql"""
            INSERT INTO fuentes (
              tipo, referencia, contenido_original, dia, voz, salida_decodificador
            )
            VALUES ('senal', ?, ?, ?, ?, ?)
          """,
          nombreBase & ", linea " & $s.linea,
          transEfectiva,
          s.dia,
          s.voz,
          s.salidaDecodificador
        )
        fuenteId = $nuevoId
        inc senalesNuevas

      db.exec(
        sql"""
          INSERT OR IGNORE INTO versiones_fuentes (version_id, fuente_id)
          VALUES (?, ?)
        """,
        destinoId,
        fuenteId
      )

    # 2. Aplicar correcciones lexicas separando el concepto solo en la lengua corregida.
    var corrAplicadas = 0
    for c in parsed.correcciones:
      let contenidoCorr =
        "CORRECCION|" & c.lengua & "|" & c.palabra & "|" &
        c.significadoAnterior & "|" & c.significadoNuevo
      let vozCorr =
        if c.lengua == "kethari": "Kethari"
        elif c.lengua == "ozh": "Ozh"
        else: ""

      let fuenteCorrId =
        if vozCorr.len > 0:
          $db.insertID(
            sql"""
              INSERT INTO fuentes (tipo, referencia, contenido_original, voz)
              VALUES ('correccion', ?, ?, ?)
            """,
            nombreBase & ", linea " & $c.linea,
            contenidoCorr,
            vozCorr
          )
        else:
          $db.insertID(
            sql"""
              INSERT INTO fuentes (tipo, referencia, contenido_original)
              VALUES ('correccion', ?, ?)
            """,
            nombreBase & ", linea " & $c.linea,
            contenidoCorr
          )

      db.exec(
        sql"""
          INSERT OR IGNORE INTO versiones_fuentes (version_id, fuente_id)
          VALUES (?, ?)
        """,
        destinoId,
        fuenteCorrId
      )

      # Buscar la entrada lexica existente en la nueva version para (idioma, forma).
      let filaEntrada = db.getRow(
        sql"""
          SELECT id, concepto_id
          FROM entradas_lexicas
          WHERE version_id = ?
            AND idioma = ?
            AND lower(forma) = lower(?)
          LIMIT 1
        """,
        destinoId,
        c.lengua,
        c.palabra
      )

      let entradaId = if filaEntrada.len >= 1: filaEntrada[0] else: ""
      let conceptoAntId = if filaEntrada.len >= 2: filaEntrada[1] else: ""

      # Capturar categorias gramaticales de la entrada original (ej. 'sustantivo').
      var categoriasIds: seq[string] = @[]
      if entradaId.len > 0:
        for catFila in db.getAllRows(
          sql"SELECT categoria_id FROM entradas_categorias WHERE entrada_id = ?",
          entradaId
        ):
          categoriasIds.add(catFila[0])

      # Crear o recuperar el concepto separado para el nuevo significado.
      let claveNuevo = crearClaveConcepto(c.significadoNuevo, reglasNorm)
      if claveNuevo.len == 0:
        raise newException(ValueError, "No se pudo generar clave de concepto para: " & c.significadoNuevo)

      let descNuevo =
        c.significadoNuevo & " (correccion en " & c.lengua & " de '" &
        c.palabra & "', antes '" & c.significadoAnterior & "')"

      db.exec(
        sql"""
          INSERT OR IGNORE INTO conceptos (clave, descripcion)
          VALUES (?, ?)
        """,
        claveNuevo,
        descNuevo
      )

      let conceptoNuevoId = db.getValue(
        sql"SELECT id FROM conceptos WHERE clave = ?",
        claveNuevo
      )

      let notaCorr =
        "Corregido desde '" & c.significadoAnterior & "' a '" &
        c.significadoNuevo & "' (" & nombreBase & ", linea " & $c.linea & ")."

      if entradaId.len > 0:
        # Reasignar UNICAMENTE la entrada de la lengua corregida al nuevo concepto;
        # las entradas de otras lenguas (ej. Ozh 'mak' = 'tierra') permanecen intactas.
        db.exec(
          sql"""
            UPDATE entradas_lexicas
            SET concepto_id = ?,
                fuente_id = ?,
                estado = 'corregido',
                notas = ?
            WHERE id = ?
          """,
          conceptoNuevoId,
          fuenteCorrId,
          notaCorr,
          entradaId
        )
      else:
        let nuevaEntradaId = db.insertID(
          sql"""
            INSERT INTO entradas_lexicas (
              concepto_id, version_id, fuente_id, idioma, forma, estado, notas
            )
            VALUES (?, ?, ?, ?, ?, 'corregido', ?)
          """,
          conceptoNuevoId,
          destinoId,
          fuenteCorrId,
          c.lengua,
          c.palabra,
          notaCorr
        )
        for catId in categoriasIds:
          db.exec(
            sql"INSERT OR IGNORE INTO entradas_categorias (entrada_id, categoria_id) VALUES (?, ?)",
            nuevaEntradaId,
            catId
          )

      # Registrar la forma en espanol asociada al nuevo concepto separado (si no existe ya).
      let formaEsNorm = normalizarBasico(c.significadoNuevo)
      let esExistente = db.getValue(
        sql"""
          SELECT id
          FROM entradas_lexicas
          WHERE version_id = ?
            AND concepto_id = ?
            AND idioma = 'es'
            AND lower(forma) = lower(?)
          LIMIT 1
        """,
        destinoId,
        conceptoNuevoId,
        formaEsNorm
      )

      var esEntradaId = esExistente
      if esEntradaId.len == 0:
        esEntradaId = $db.insertID(
          sql"""
            INSERT INTO entradas_lexicas (
              concepto_id, version_id, fuente_id, idioma, forma, estado, notas
            )
            VALUES (?, ?, ?, 'es', ?, 'corregido', ?)
          """,
          conceptoNuevoId,
          destinoId,
          fuenteCorrId,
          formaEsNorm,
          notaCorr
        )

      for catId in categoriasIds:
        db.exec(
          sql"INSERT OR IGNORE INTO entradas_categorias (entrada_id, categoria_id) VALUES (?, ?)",
          esEntradaId,
          catId
        )

      # Registrar auditoria explicita en correcciones_lexicas.
      if conceptoAntId.len > 0:
        db.exec(
          sql"""
            INSERT INTO correcciones_lexicas (
              version_id, version_anterior_id, fuente_id, idioma, forma,
              concepto_anterior_id, significado_anterior,
              concepto_nuevo_id, significado_nuevo
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          """,
          destinoId,
          origen.id,
          fuenteCorrId,
          c.lengua,
          c.palabra,
          conceptoAntId,
          c.significadoAnterior,
          conceptoNuevoId,
          c.significadoNuevo
        )
      else:
        db.exec(
          sql"""
            INSERT INTO correcciones_lexicas (
              version_id, version_anterior_id, fuente_id, idioma, forma,
              concepto_anterior_id, significado_anterior,
              concepto_nuevo_id, significado_nuevo
            )
            VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)
          """,
          destinoId,
          origen.id,
          fuenteCorrId,
          c.lengua,
          c.palabra,
          c.significadoAnterior,
          conceptoNuevoId,
          c.significadoNuevo
        )

      inc corrAplicadas

    let detalleFinal =
      "Version " & nombreVersion & " creada desde " & origen.nombre &
      ": " & $parsed.senales.len & " senales (" & $senalesNuevas & " nuevas), " &
      $corrAplicadas & " correcciones lexicas aplicadas."

    db.exec(
      sql"""
        UPDATE cargas
        SET estado = 'aplicada',
            version_id = ?,
            detalle = ?
        WHERE id = ?
      """,
      destinoId,
      detalleFinal,
      cargaId
    )

    let verCreada = obtenerVersionConFecha(db, destinoId)
    db.exec(sql"COMMIT")

    result = ResultadoCarga(
      cargaId: cargaId,
      rutaResuelta: rutaResuelta,
      versionId: destinoId,
      versionNombre: verCreada.nombre,
      versionFecha: verCreada.creadaEn,
      senalesProcesadas: parsed.senales.len,
      senalesNuevas: senalesNuevas,
      correccionesAplicadas: corrAplicadas,
      detalle: detalleFinal
    )

  except CatchableError:
    db.exec(sql"ROLLBACK")
    raise
