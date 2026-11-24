import std/[os, options]
import base_datos
import numeros

proc main() =
  if paramCount() != 1:
    quit(
      "Uso: prueba_numeros <ruta_base>",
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

  doAssert reglasNumericas.len > 0,
    "No se cargaron reglas numericas"

  doAssert reglasNormalizacion.len > 0,
    "No se cargaron reglas de normalizacion"

  let casos = [
    ("quince", "simple", 15),
    ("dieciseis", "simple", 16),
    ("VEINTIDÓS", "simple", 22),
    ("cero", "cero", 0),
    ("un", "unidad_ambigua", 1),
    ("una", "unidad_ambigua", 1),
    ("ciento", "centena", 100),
    ("quinientas", "centena", 500),
    ("mil", "millar", 1000)
  ]

  for caso in casos:
    let ficha = buscarNumero(
      caso[0],
      reglasNumericas,
      reglasNormalizacion
    )

    doAssert ficha.isSome,
      "No se reconocio: " & caso[0]

    let numero = ficha.get()

    doAssert numero.grupo == caso[1],
      "Grupo incorrecto para: " & caso[0]

    doAssert numero.valor == some(caso[2]),
      "Valor incorrecto para: " & caso[0]

  let conector = buscarNumero(
    "y",
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert conector.isSome
  doAssert conector.get().grupo == "conector"
  doAssert conector.get().valor.isNone

  let desconocido = buscarNumero(
    "agua",
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert desconocido.isNone

  echo "Pruebas de vocabulario numerico: OK"

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)