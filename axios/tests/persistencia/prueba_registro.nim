import std/os
import db_connector/db_sqlite

proc main() =
  if paramCount() != 1:
    quit(
      "Uso: prueba_registro <ruta_de_la_base>",
      QuitFailure
    )

  let ruta = paramStr(1)

  if not fileExists(ruta):
    quit("No existe la base: " & ruta, QuitFailure)

  let db = open(ruta, "", "", "")

  defer:
    db.close()

  db.exec(sql"PRAGMA foreign_keys = ON")

  let versionId = db.getValue(
    sql"""
      SELECT id
      FROM versiones_conocimiento
      WHERE nombre = ?
    """,
    "inicial-1"
  )

  if versionId.len == 0:
    raise newException(
      ValueError,
      "La base no contiene la version inicial-1"
    )

  stdout.write("Escribe una pregunta: ")
  let pregunta = stdin.readLine()

  # Conservamos exactamente el texto recibido.
  let preguntaId = db.insertID(
    sql"""
      INSERT INTO preguntas (
        version_id,
        texto_original
      )
      VALUES (?, ?)
    """,
    versionId,
    pregunta
  )

  echo ""
  echo "Pregunta registrada con ID: ", preguntaId

  let registro = db.getRow(
    sql"""
      SELECT texto_original, estado, recibida_en
      FROM preguntas
      WHERE id = ?
    """,
    preguntaId
  )

  echo "Texto original: ", registro[0]
  echo "Estado: ", registro[1]
  echo "Fecha UTC: ", registro[2]

  # El trigger de SQLite crea estas filas.
  # No debemos insertarlas otra vez desde Nim.
  let destinos = db.getAllRows(
    sql"""
      SELECT idioma, estado
      FROM traducciones
      WHERE pregunta_id = ?
      ORDER BY idioma
    """,
    preguntaId
  )

  echo ""
  echo "Destinos creados: ", destinos.len

  for destino in destinos:
    echo destino[0], ": ", destino[1]

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)