import std/os
import db_connector/db_sqlite

proc main() =
  # Recibimos la ruta de la base como argumento.
  if paramCount() != 1:
    quit(
      "Uso: prueba_bd <ruta_de_la_base>",
      QuitFailure
    )

  let ruta = paramStr(1)

  # Evitamos abrir por equivocación una base nueva y vacía.
  if not fileExists(ruta):
    quit("No existe la base: " & ruta, QuitFailure)

  let db = open(ruta, "", "", "")

  # Cierra la conexión al salir, incluso si ocurre un error.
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

  let cantidadPalabras = db.getValue(
    sql"""
      SELECT COUNT(*)
      FROM entradas_lexicas
      WHERE version_id = ?
    """,
    versionId
  )

  let cantidadReglas = db.getValue(
    sql"""
      SELECT COUNT(*)
      FROM reglas
      WHERE version_id = ?
    """,
    versionId
  )

  echo "Conexion correcta"
  echo "Entradas lexicas: ", cantidadPalabras
  echo "Reglas: ", cantidadReglas

  stdout.write("Escribe una palabra en español: ")
  let palabra = stdin.readLine()

  let resultados = db.getAllRows(
    sql"""
      SELECT
        destino.idioma,
        destino.forma,
        destino.estado,
        destino.notas
      FROM entradas_lexicas AS origen
      JOIN entradas_lexicas AS destino
        ON destino.concepto_id = origen.concepto_id
       AND destino.version_id = origen.version_id
      WHERE origen.idioma = 'es'
        AND origen.forma = ?
        AND origen.version_id = ?
        AND destino.idioma IN ('kethari', 'ozh')
      ORDER BY destino.idioma, destino.forma
    """,
    palabra,
    versionId
  )

  if resultados.len == 0:
    echo "No se encontraron equivalencias."
  else:
    for fila in resultados:
      echo fila[0], ": ", fila[1], " [", fila[2], "]"

      if fila[3].len > 0:
        echo "  Nota: ", fila[3]

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)