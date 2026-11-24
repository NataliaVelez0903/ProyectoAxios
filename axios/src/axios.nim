import std/os
import base_datos
import normalizador

proc main() =
  if paramCount() < 1 or paramCount() > 2:
    quit(
      "Uso: axios <ruta_base> [version_conocimiento]",
      QuitFailure
    )

  let ruta = paramStr(1)

  let nombreVersion =
    if paramCount() == 2:
      paramStr(2)
    else:
      "inicial-1"

  let db = abrirBase(ruta)

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(db, nombreVersion)

  let reglas = cargarReglasNormalizacion(
    db,
    versionId
  )

  echo "Proyecto Axios"
  echo "Version de conocimiento: ", nombreVersion
  echo "Reglas de normalizacion: ", reglas.len

  stdout.write("Escribe una pregunta: ")
  let textoOriginal = stdin.readLine()

  let preguntaId = registrarPregunta(
    db,
    versionId,
    textoOriginal
  )

  let textoNormalizado = normalizar(
    textoOriginal,
    reglas
  )

  let claveBusqueda = crearClaveBusqueda(
    textoNormalizado,
    reglas
  )

  guardarNormalizacion(
    db,
    preguntaId,
    textoNormalizado
  )

  echo ""
  echo "Pregunta registrada con ID: ", preguntaId
  echo "Texto original: ", textoOriginal
  echo "Texto normalizado: ", textoNormalizado
  echo "Clave de busqueda: ", claveBusqueda
  echo "Estado: pendiente de las siguientes fases"

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)