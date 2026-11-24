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

  echo "Proyecto Axios"
  echo "Version de conocimiento: ", nombreVersion

  stdout.write("Escribe una pregunta: ")
  let textoOriginal = stdin.readLine()

  let preguntaId = registrarPregunta(
    db,
    versionId,
    textoOriginal
  )

  let textoNormalizado = normalizarBasico(textoOriginal)

  guardarNormalizacionBasica(
    db,
    preguntaId,
    textoNormalizado
  )

  echo ""
  echo "Pregunta registrada con ID: ", preguntaId
  echo "Texto original: ", textoOriginal
  echo "Normalizacion basica: ", textoNormalizado
  echo "Estado: pendiente de las siguientes fases"

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)