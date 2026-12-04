import std/os
import base_datos
import corrector

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_corrector <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(db, "numeros-1")

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let reglasNumericas = cargarReglasNumericas(
    db,
    versionId
  )

  let palabras = cargarVocabularioEspanol(
    db,
    versionId
  )

  let vocabularioReal = construirVocabulario(
    palabras,
    reglasNumericas
  )

  doAssert vocabularioReal.len > 0

  echo "Palabras cargadas: ", vocabularioReal.len

  # Vocabulario controlado para probar el corrector.
  let vocabulario = [
    "agua",
    "paz",
    "casa",
    "caza",
    "llegan",
    "cuándo",
    "envío",
    "envió",
    "gato",
    "rato"
  ]

  let casos = [
    ("agua", ecValida),
    ("aguat", ecSugerida),
    ("llegn", ecSugerida),
    ("cuando", ecEquivalente),
    ("envio", ecAmbigua),
    ("pato", ecAmbigua),
    ("caza", ecValida),
    ("xyz", ecDesconocida)
  ]

  for caso in casos:

    let evaluacion = evaluarPalabra(
      caso[0],
      vocabulario,
      reglasNormalizacion
    )

    doAssert evaluacion.estado == caso[1],
      "Estado incorrecto para: " & caso[0]

    echo ""
    echo "Palabra: ", evaluacion.original
    echo "Estado: ", evaluacion.estado
    echo "Distancia: ", evaluacion.distancia
    echo "Candidatos: ", evaluacion.candidatos

  # Verificar que no se cambie una palabra valida.
  let valida = evaluarPalabra(
    "caza",
    vocabulario,
    reglasNormalizacion
  )

  doAssert valida.candidatos == @["caza"]

  # Verificar que se conserven los empates.
  let empate = evaluarPalabra(
    "pato",
    vocabulario,
    reglasNormalizacion
  )

  doAssert empate.candidatos == @["gato", "rato"]
  doAssert empate.distancia == 1

  # Verificar ambiguedad por tildes.
  let tildes = evaluarPalabra(
    "envio",
    vocabulario,
    reglasNormalizacion
  )

  doAssert tildes.candidatos.len == 2
  doAssert "envío" in tildes.candidatos
  doAssert "envió" in tildes.candidatos

  # Pruebas con el vocabulario real de SQLite.
  let agua = evaluarPalabra(
    "agua",
    vocabularioReal,
    reglasNormalizacion
  )

  doAssert agua.estado == ecValida

  let numero = evaluarPalabra(
    "dieciseis",
    vocabularioReal,
    reglasNormalizacion
  )

  doAssert numero.estado == ecEquivalente
  doAssert "dieciséis" in numero.candidatos

  echo ""
  echo "Pruebas del corrector: OK"


when isMainModule:
  main()