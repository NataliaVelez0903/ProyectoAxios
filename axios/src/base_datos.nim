import std/os
import db_connector/db_sqlite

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
