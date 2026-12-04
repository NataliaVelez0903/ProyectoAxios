import std/[os, options]
import base_datos
import normalizador
import lexico
import numeros_en_texto

proc main() =
  if paramCount() != 1:
    quit("Uso: prueba_numeros_texto <ruta_base>", QuitFailure)

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(db, "numeros-1")
  let reglasNumericas = cargarReglasNumericas(db, versionId)
  let reglasNormalizacion = cargarReglasNormalizacion(db, versionId)

  let casos = [
    ("tenemos dos mil quince libros", 2015),
    ("llegan treinta y dos personas", 32),
    ("necesitamos cien litros", 100),
    ("tenemos veintidos libros", 22),
    ("llegan 15 personas", 15),
    ("tenemos cero errores", 0),
    ("nueve mil novecientos noventa y nueve", 9999)
  ]

  for caso in casos:
    let texto = normalizar(caso[0], reglasNormalizacion)
    let tokens = tokenizar(texto)

    let cantidades = analizarNumeros(
      tokens,
      reglasNumericas,
      reglasNormalizacion
    )

    doAssert cantidades.len == 1, caso[0]
    doAssert cantidades[0].estado == enValido, caso[0]
    doAssert cantidades[0].valor == some(caso[1]), caso[0]

    echo caso[0]
    echo "Numero: ", cantidades[0].valor.get()
    echo "Posiciones: ",
         cantidades[0].inicio, " - ",
         cantidades[0].fin
    echo ""

  let posiciones = analizarNumeros(
    tokenizar("tenemos dos mil quince libros"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert posiciones.len == 1
  doAssert posiciones[0].inicio == 8
  doAssert posiciones[0].fin == 22
  doAssert posiciones[0].desdeToken == 1
  doAssert posiciones[0].hastaToken == 4

  let ambiguos = analizarNumeros(
    tokenizar("tenemos una casa"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert ambiguos.len == 1
  doAssert ambiguos[0].estado == enAmbiguo
  doAssert ambiguos[0].valor == some(1)

  let incorrectos = analizarNumeros(
    tokenizar("tenemos treinta y quince libros"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert incorrectos.len == 1
  doAssert incorrectos[0].estado == enNoConvertido
  doAssert incorrectos[0].valor.isNone

  let fueraLimite = analizarNumeros(
    tokenizar("tenemos 10000 libros"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert fueraLimite.len == 1
  doAssert fueraLimite[0].estado == enNoConvertido

  let separados = analizarNumeros(
    tokenizar("dos y tres"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert separados.len == 2
  doAssert separados[0].valor == some(2)
  doAssert separados[1].valor == some(3)

  let sinNumeros = analizarNumeros(
    tokenizar("queremos agua"),
    reglasNumericas,
    reglasNormalizacion
  )

  doAssert sinNumeros.len == 0

  echo "Pruebas de numeros en oraciones: OK"

when isMainModule:
  main()
