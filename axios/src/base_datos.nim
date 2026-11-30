import std/[os, strutils, unicode]
import db_connector/db_sqlite

type
  RegistroHistorial* = object
    preguntaId*: int64
    recibidaEn*: string
    versionNombre*: string
    textoOriginal*: string
    textoCorregido*: string
    estado*: string
    detalle*: string
    numCorrecciones*: int
    kethariTexto*: string
    kethariEstado*: string
    kethariDetalle*: string
    ozhTexto*: string
    ozhEstado*: string
    ozhDetalle*: string

  EntradaConcepto* = object
    concepto*: string
    descripcion*: string
    espanol*: seq[string]
    kethari*: seq[string]
    ozh*: seq[string]
    fuentes*: seq[string]
    notas*: seq[string]

  CambioHistoricoPalabra* = object
    versionNombre*: string
    vigenteDesde*: string
    idioma*: string
    forma*: string
    significadoAnterior*: string
    significadoNuevo*: string
    registradaEn*: string

  ResultadoConsultaPalabra* = object
    termino*: string
    versionId*: string
    versionNombre*: string
    versionFecha*: string
    fechaConsultada*: string
    conceptos*: seq[EntradaConcepto]
    cambiosHistoricos*: seq[CambioHistoricoPalabra]

proc abrirBase*(ruta: string): DbConn =
  if not fileExists(ruta):
    raise newException(
      IOError,
      "No existe la base: " & ruta
    )

  result = open(ruta, "", "", "")

  try:
    result.exec(sql"PRAGMA foreign_keys = ON")
  except CatchableError:
    result.close()
    raise

proc cerrarBase*(db: DbConn) =
  db.close()

proc obtenerVersion*(db: DbConn, nombre: string): string =
  result = db.getValue(
    sql"""
      SELECT id
      FROM versiones_conocimiento
      WHERE nombre = ?
    """,
    nombre
  )

  if result.len == 0:
    raise newException(
      ValueError,
      "No existe la version de conocimiento: " & nombre
    )

proc obtenerVersionActual*(db: DbConn): tuple[id, nombre: string] =
  let fila = db.getRow(
    sql"""
      SELECT id, nombre
      FROM versiones_conocimiento
      ORDER BY id DESC
      LIMIT 1
    """
  )

  if fila.len < 2 or fila[0].len == 0:
    raise newException(
      ValueError,
      "No existen versiones de conocimiento en la base"
    )

  result = (id: fila[0], nombre: fila[1])

proc registrarPregunta*(
  db: DbConn,
  versionId: string,
  texto: string
): int64 =
  result = db.insertID(
    sql"""
      INSERT INTO preguntas (
        version_id,
        texto_original
      )
      VALUES (?, ?)
    """,
    versionId,
    texto
  )

proc guardarNormalizacion*(
  db: DbConn,
  preguntaId: int64,
  textoNormalizado: string
) =
  db.exec(sql"BEGIN IMMEDIATE")

  try:
    let filas = db.execAffectedRows(
      sql"""
        UPDATE preguntas
        SET texto_normalizado = ?
        WHERE id = ?
          AND estado = 'pendiente'
      """,
      textoNormalizado,
      preguntaId
    )

    if filas != 1:
      raise newException(
        ValueError,
        "La pregunta no existe o ya no esta pendiente"
      )

    db.exec(
      sql"""
        INSERT INTO trazas (
          pregunta_id,
          paso,
          fase,
          entrada,
          salida,
          estado
        )
        SELECT
          p.id,
          (
            SELECT COALESCE(MAX(t.paso), 0) + 1
            FROM trazas AS t
            WHERE t.pregunta_id = p.id
          ),
          'normalizacion',
          p.texto_original,
          p.texto_normalizado,
          'ok'
        FROM preguntas AS p
        WHERE p.id = ?
      """,
      preguntaId
    )

    db.exec(sql"COMMIT")

  except CatchableError:
    db.exec(sql"ROLLBACK")
    raise

proc cargarReglasNormalizacion*(
  db: DbConn,
  versionId: string
): seq[tuple[clave, valor: string]] =
  let filas = db.getAllRows(
    sql"""
      SELECT clave, valor
      FROM reglas
      WHERE version_id = ?
        AND idioma = 'es'
        AND estado = 'documentada'
        AND clave LIKE 'normalizacion.%'
      ORDER BY length(clave) DESC, clave
    """,
    versionId
  )

  for fila in filas:
    result.add((
      clave: fila[0],
      valor: fila[1]
    ))

proc cargarReglasNumericas*(
  db: DbConn,
  versionId: string
): seq[tuple[clave, valor: string]] =
  let filas = db.getAllRows(
    sql"""
      SELECT clave, valor
      FROM reglas
      WHERE version_id = ?
        AND idioma = 'es'
        AND estado = 'documentada'
        AND clave LIKE 'numero.%'
      ORDER BY clave
    """,
    versionId
  )

  for fila in filas:
    result.add((
      clave: fila[0],
      valor: fila[1]
    ))

proc cargarVocabularioEspanol*(
  db: DbConn,
  versionId: string
): seq[string] =
  let filas = db.getAllRows(
    sql"""
      SELECT DISTINCT forma
      FROM entradas_lexicas
      WHERE version_id = ?
        AND idioma = 'es'
      ORDER BY forma
    """,
    versionId
  )

  for fila in filas:
    result.add(fila[0])

proc cargarReglasMorfologicas*(
  db: DbConn,
  versionId: string
): seq[tuple[clave, valor: string]] =
  let filas = db.getAllRows(
    sql"""
      SELECT clave, valor
      FROM reglas
      WHERE version_id = ?
        AND idioma = 'es'
        AND estado = 'documentada'
        AND clave LIKE 'morfologia.%'
      ORDER BY clave
    """,
    versionId
  )

  for fila in filas:
    result.add((
      clave: fila[0],
      valor: fila[1]
    ))

proc cargarReglasSintaxis*(
  db: DbConn,
  versionId: string
): seq[tuple[clave, valor: string]] =
  let filas = db.getAllRows(
    sql"""
      SELECT clave, valor
      FROM reglas
      WHERE version_id = ?
        AND idioma = 'es'
        AND estado = 'documentada'
        AND clave LIKE 'sintaxis.%'
      ORDER BY clave
    """,
    versionId
  )

  for fila in filas:
    result.add((
      clave: fila[0],
      valor: fila[1]
    ))

proc cargarFormasPorCategoria*(
  db: DbConn,
  versionId: string,
  idioma: string,
  categoria: string
): seq[string] =
  let filas = db.getAllRows(
    sql"""
      SELECT DISTINCT e.forma
      FROM entradas_lexicas AS e
      JOIN entradas_categorias AS ec ON ec.entrada_id = e.id
      JOIN categorias_gramaticales AS g ON g.id = ec.categoria_id
      WHERE e.version_id = ?
        AND e.idioma = ?
        AND g.codigo = ?
      ORDER BY e.forma
    """,
    versionId,
    idioma,
    categoria
  )

  for fila in filas:
    result.add(fila[0])

proc cargarVerbosEspanol*(
  db: DbConn,
  versionId: string
): seq[string] =
  cargarFormasPorCategoria(db, versionId, "es", "verbo")

proc cargarSustantivosEspanol*(
  db: DbConn,
  versionId: string
): seq[string] =
  cargarFormasPorCategoria(db, versionId, "es", "sustantivo")

proc cargarFormasConCategoria*(
  db: DbConn,
  versionId: string,
  idioma: string
): seq[tuple[concepto, forma, estado, notas, categoria: string]] =
  let filas = db.getAllRows(
    sql"""
      SELECT c.clave, e.forma, e.estado, e.notas, COALESCE(g.codigo, '')
      FROM entradas_lexicas AS e
      JOIN conceptos AS c ON c.id = e.concepto_id
      LEFT JOIN entradas_categorias AS ec ON ec.entrada_id = e.id
      LEFT JOIN categorias_gramaticales AS g ON g.id = ec.categoria_id
      WHERE e.version_id = ?
        AND e.idioma = ?
      ORDER BY c.clave, e.forma
    """,
    versionId,
    idioma
  )

  for fila in filas:
    result.add((
      concepto: fila[0],
      forma: fila[1],
      estado: fila[2],
      notas: fila[3],
      categoria: fila[4]
    ))

proc normalizarFechaLimite*(fecha: string): string =
  let limpia = fecha.strip().replace("T", " ")
  if limpia.len == 10:
    return limpia & " 23:59:59"
  result = limpia

proc normalizarFechaDesde*(fecha: string): string =
  let limpia = fecha.strip().replace("T", " ")
  if limpia.len == 10:
    return limpia & " 00:00:00"
  result = limpia

proc obtenerVersionEnFecha*(
  db: DbConn,
  fecha: string
): tuple[id, nombre, creadaEn: string] =
  let limite = normalizarFechaLimite(fecha)
  let fila = db.getRow(
    sql"""
      SELECT id, nombre, creada_en
      FROM versiones_conocimiento
      WHERE creada_en <= ?
      ORDER BY creada_en DESC, id DESC
      LIMIT 1
    """,
    limite
  )

  if fila.len < 3 or fila[0].len == 0:
    raise newException(
      ValueError,
      "No existe ninguna version de conocimiento vigente para la fecha: " & fecha
    )

  result = (id: fila[0], nombre: fila[1], creadaEn: fila[2])

proc obtenerVersionConFecha*(
  db: DbConn,
  versionId: string
): tuple[id, nombre, creadaEn: string] =
  let fila = db.getRow(
    sql"""
      SELECT id, nombre, creada_en
      FROM versiones_conocimiento
      WHERE id = ?
    """,
    versionId
  )
  if fila.len < 3 or fila[0].len == 0:
    raise newException(ValueError, "Version no encontrada: " & versionId)
  result = (id: fila[0], nombre: fila[1], creadaEn: fila[2])

proc guardarTraza*(
  db: DbConn,
  preguntaId: int64,
  fase: string,
  entrada: string,
  salida: string,
  estado: string
) =
  let estadoValido =
    if estado in ["ok", "error", "retenida"]: estado
    else: "ok"
  db.exec(
    sql"""
      INSERT INTO trazas (
        pregunta_id,
        paso,
        fase,
        entrada,
        salida,
        estado
      )
      VALUES (
        ?,
        (
          SELECT COALESCE(MAX(t.paso), 0) + 1
          FROM trazas AS t
          WHERE t.pregunta_id = ?
        ),
        ?,
        ?,
        ?,
        ?
      )
    """,
    preguntaId,
    preguntaId,
    fase,
    entrada,
    salida,
    estadoValido
  )

proc guardarResultadoTraduccion*(
  db: DbConn,
  preguntaId: int64,
  idioma: string,
  texto: string,
  estado: string,
  detalle: string
) =
  if estado == "valida":
    db.exec(
      sql"""
        UPDATE traducciones
        SET texto = ?,
            estado = 'valida',
            validada_en = CURRENT_TIMESTAMP,
            detalle = ?
        WHERE pregunta_id = ?
          AND idioma = ?
      """,
      texto,
      detalle,
      preguntaId,
      idioma
    )
  else:
    db.exec(
      sql"""
        UPDATE traducciones
        SET texto = ?,
            estado = ?,
            validada_en = NULL,
            detalle = ?
        WHERE pregunta_id = ?
          AND idioma = ?
      """,
      texto,
      estado,
      detalle,
      preguntaId,
      idioma
    )

proc finalizarPregunta*(
  db: DbConn,
  preguntaId: int64,
  riTexto: string,
  estado: string,
  detalle: string
) =
  db.exec(
    sql"""
      UPDATE preguntas
      SET representacion_intermedia = ?,
          estado = ?,
          detalle = ?
      WHERE id = ?
    """,
    riTexto,
    estado,
    detalle,
    preguntaId
  )

proc consultarHistorial*(
  db: DbConn,
  desdeFecha: string = ""
): seq[RegistroHistorial] =
  let filas =
    if desdeFecha.strip().len > 0:
      let desde = normalizarFechaDesde(desdeFecha)
      db.getAllRows(
        sql"""
          SELECT
            p.id,
            p.recibida_en,
            v.nombre,
            p.texto_original,
            COALESCE(p.texto_corregido, ''),
            p.estado,
            p.detalle,
            (SELECT COUNT(*) FROM correcciones c WHERE c.pregunta_id = p.id),
            COALESCE(tk.texto, ''),
            COALESCE(tk.estado, 'pendiente'),
            COALESCE(tk.detalle, ''),
            COALESCE(toz.texto, ''),
            COALESCE(toz.estado, 'pendiente'),
            COALESCE(toz.detalle, '')
          FROM preguntas AS p
          JOIN versiones_conocimiento AS v ON v.id = p.version_id
          LEFT JOIN traducciones AS tk ON tk.pregunta_id = p.id AND tk.idioma = 'kethari'
          LEFT JOIN traducciones AS toz ON toz.pregunta_id = p.id AND toz.idioma = 'ozh'
          WHERE p.recibida_en >= ?
          ORDER BY p.id ASC
        """,
        desde
      )
    else:
      db.getAllRows(
        sql"""
          SELECT
            p.id,
            p.recibida_en,
            v.nombre,
            p.texto_original,
            COALESCE(p.texto_corregido, ''),
            p.estado,
            p.detalle,
            (SELECT COUNT(*) FROM correcciones c WHERE c.pregunta_id = p.id),
            COALESCE(tk.texto, ''),
            COALESCE(tk.estado, 'pendiente'),
            COALESCE(tk.detalle, ''),
            COALESCE(toz.texto, ''),
            COALESCE(toz.estado, 'pendiente'),
            COALESCE(toz.detalle, '')
          FROM preguntas AS p
          JOIN versiones_conocimiento AS v ON v.id = p.version_id
          LEFT JOIN traducciones AS tk ON tk.pregunta_id = p.id AND tk.idioma = 'kethari'
          LEFT JOIN traducciones AS toz ON toz.pregunta_id = p.id AND toz.idioma = 'ozh'
          ORDER BY p.id ASC
        """
      )

  for f in filas:
    result.add(RegistroHistorial(
      preguntaId: parseBiggestInt(f[0]),
      recibidaEn: f[1],
      versionNombre: f[2],
      textoOriginal: f[3],
      textoCorregido: f[4],
      estado: f[5],
      detalle: f[6],
      numCorrecciones: parseInt(f[7]),
      kethariTexto: f[8],
      kethariEstado: f[9],
      kethariDetalle: f[10],
      ozhTexto: f[11],
      ozhEstado: f[12],
      ozhDetalle: f[13]
    ))

proc claveSinTildesSimple(
  texto: string,
  reglasNorm: openArray[tuple[clave, valor: string]]
): string =
  result = unicode.toLower(texto.strip())
  const pref = "normalizacion.busqueda."
  for r in reglasNorm:
    if r.clave.startsWith(pref):
      let orig = r.clave[pref.len .. ^1]
      if orig.len > 0:
        result = result.replace(orig, r.valor)

proc consultarPalabra*(
  db: DbConn,
  termino: string,
  fecha: string = ""
): ResultadoConsultaPalabra =
  let verInfo =
    if fecha.strip().len > 0:
      obtenerVersionEnFecha(db, fecha)
    else:
      let act = obtenerVersionActual(db)
      obtenerVersionConFecha(db, act.id)

  result = ResultadoConsultaPalabra(
    termino: termino.strip(),
    versionId: verInfo.id,
    versionNombre: verInfo.nombre,
    versionFecha: verInfo.creadaEn,
    fechaConsultada: fecha.strip(),
    conceptos: @[],
    cambiosHistoricos: @[]
  )

  let reglasNorm = cargarReglasNormalizacion(db, verInfo.id)
  let busqLower = unicode.toLower(termino.strip())
  let busqClave = claveSinTildesSimple(termino, reglasNorm)

  # Buscar conceptos coincidentes en cualquiera de las tres lenguas (exacto o sin tildes).
  let todas = db.getAllRows(
    sql"""
      SELECT DISTINCT c.id, c.clave, c.descripcion, e.forma
      FROM entradas_lexicas AS e
      JOIN conceptos AS c ON c.id = e.concepto_id
      WHERE e.version_id = ?
      ORDER BY c.clave
    """,
    verInfo.id
  )

  var conceptosIds: seq[tuple[id, clave, desc: string]] = @[]
  for f in todas:
    let formaLow = unicode.toLower(f[3])
    let formaClave = claveSinTildesSimple(f[3], reglasNorm)
    if formaLow == busqLower or formaClave == busqClave or unicode.toLower(f[1]) == busqLower:
      var ya = false
      for c in conceptosIds:
        if c.id == f[0]:
          ya = true
          break
      if not ya:
        conceptosIds.add((id: f[0], clave: f[1], desc: f[2]))

  for c in conceptosIds:
    var ec = EntradaConcepto(
      concepto: c.clave,
      descripcion: c.desc,
      espanol: @[],
      kethari: @[],
      ozh: @[],
      fuentes: @[],
      notas: @[]
    )
    let filas = db.getAllRows(
      sql"""
        SELECT e.idioma, e.forma, e.estado, e.notas, f.tipo, f.referencia
        FROM entradas_lexicas AS e
        JOIN fuentes AS f ON f.id = e.fuente_id
        WHERE e.version_id = ?
          AND e.concepto_id = ?
        ORDER BY e.idioma, e.forma
      """,
      verInfo.id,
      c.id
    )
    for f in filas:
      let etiqueta = f[1] & " [" & f[2] & "]"
      case f[0]
      of "es":
        if etiqueta notin ec.espanol: ec.espanol.add(etiqueta)
      of "kethari":
        if etiqueta notin ec.kethari: ec.kethari.add(etiqueta)
      of "ozh":
        if etiqueta notin ec.ozh: ec.ozh.add(etiqueta)
      else:
        discard
      let refFuente = f[4] & ": " & f[5]
      if refFuente notin ec.fuentes:
        ec.fuentes.add(refFuente)
      if f[3].len > 0 and f[3] notin ec.notas:
        ec.notas.add(f[3])
    result.conceptos.add(ec)

  # Consultar historial de correcciones lexicas registradas para este termino o sus significados.
  let cambios = db.getAllRows(
    sql"""
      SELECT
        v.nombre,
        v.creada_en,
        cl.idioma,
        cl.forma,
        cl.significado_anterior,
        cl.significado_nuevo,
        cl.registrada_en
      FROM correcciones_lexicas AS cl
      JOIN versiones_conocimiento AS v ON v.id = cl.version_id
      WHERE lower(cl.forma) = lower(?)
         OR lower(cl.significado_anterior) = lower(?)
         OR lower(cl.significado_nuevo) = lower(?)
      ORDER BY cl.id ASC
    """,
    busqLower,
    busqLower,
    busqLower
  )

  for ch in cambios:
    result.cambiosHistoricos.add(CambioHistoricoPalabra(
      versionNombre: ch[0],
      vigenteDesde: ch[1],
      idioma: ch[2],
      forma: ch[3],
      significadoAnterior: ch[4],
      significadoNuevo: ch[5],
      registradaEn: ch[6]
    ))
