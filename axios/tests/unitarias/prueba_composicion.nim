import std/[os, options]
import base_datos
import numeros

proc main() =
  if paramCount() != 1:
    quit(
      "Uso: prueba_composicion <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(db, "numeros-1")

  let reglasNumericas = cargarReglasNumericas(
    db,
    versionId
  )

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let casosValidos = [
    ("cero", 0),
    ("uno", 1),
    ("quince", 15),
    ("dieciseis", 16),
    ("VEINTIDÓS", 22),
    ("treinta y dos", 32),
    ("noventa y nueve", 99),
    ("cien", 100),
    ("ciento cinco", 105),
    ("doscientos quince", 215),
    ("quinientas treinta y dos", 532),
    ("mil", 1000),
    ("mil cien", 1100),
    ("dos mil quince", 2015),
    ("dos mil trescientos cuarenta y cinco", 2345),
    ("nueve mil novecientos noventa y nueve", 9999)
  ]

  for caso in casosValidos:
    let numero = convertirNumero(
      caso[0],
      reglasNumericas,
      reglasNormalizacion
    )

    doAssert numero == some(caso[1]),
      "Error al convertir: " & caso[0]

    echo caso[0], " -> ", numero.get()

  let casosInvalidos = [
    "",
    "agua",
    "un",
    "una",
    "ciento",
    "cien cinco",
    "treinta y quince",
    "treinta dos",
    "treinta y",
    "dos mil mil",
    "uno mil",
    "diez mil",
    "mil cero",
    "cero cinco"
  ]

  for caso in casosInvalidos:
    let numero = convertirNumero(
      caso,
      reglasNumericas,
      reglasNormalizacion
    )

    doAssert numero.isNone,
      "Se acepto una expresion invalida o ambigua: " & caso

    echo "No convertido: ", caso

  echo ""
  echo "Pruebas de composicion numerica: OK"

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)