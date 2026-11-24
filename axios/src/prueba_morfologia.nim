import std/os
import base_datos
import morfologia

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_morfologia <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(
    db,
    "morfologia-1"
  )

  let reglas = cargarReglasMorfologicas(
    db,
    versionId
  )

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let vocabulario = cargarVocabularioEspanol(
    db,
    versionId
  )

  let verbos = seleccionarVerbosRegulares(
    vocabulario
  )

  let formas = generarFormasRegulares(
    verbos,
    reglas
  )

  doAssert reglas.len == 72
  doAssert verbos.len == 5
  doAssert formas.len == 125

  echo "Reglas morfologicas: ", reglas.len
  echo "Verbos regulares: ", verbos.len
  echo "Formas generadas: ", formas.len

  let casos = [
    ("llegas", "llegar", "lleg", 2, "singular", "presente"),
    ("llegaron", "llegar", "lleg", 3, "plural", "preterito"),
    ("llegaban", "llegar", "lleg", 3, "plural", "imperfecto"),
    ("llegarán", "llegar", "lleg", 3, "plural", "futuro"),
    ("escuchan", "escuchar", "escuch", 3, "plural", "presente"),
    ("esperaste", "esperar", "esper", 2, "singular", "preterito"),
    ("visitarán", "visitar", "visit", 3, "plural", "futuro"),
    ("llegué", "llegar", "lleg", 1, "singular", "preterito"),
    ("llegue", "llegar", "lleg", 1, "singular", "preterito")
  ]

  for caso in casos:

    let interpretaciones = analizarVerbo(
      caso[0],
      formas,
      reglasNormalizacion
    )

    var encontrada = false

    echo ""
    echo "Palabra: ", caso[0]

    for verbo in interpretaciones:

      echo "Infinitivo: ", verbo.infinitivo
      echo "Raiz: ", verbo.raiz
      echo "Persona: ", verbo.persona
      echo "Numero: ", verbo.numero
      echo "Tiempo: ", verbo.tiempo
      echo "Forma: ", verbo.forma

      if verbo.infinitivo == caso[1] and
         verbo.raiz == caso[2] and
         verbo.persona == caso[3] and
         verbo.numero == caso[4] and
         verbo.tiempo == caso[5]:

        encontrada = true

    doAssert encontrada,
      "No se encontro la interpretacion de: " & caso[0]

  # Comprobamos una conjugacion ambigua.
  let ambiguos = analizarVerbo(
    "hablamos",
    formas,
    reglasNormalizacion
  )

  doAssert ambiguos.len == 2

  var presente = false
  var preterito = false

  echo ""
  echo "Interpretaciones de hablamos:"

  for verbo in ambiguos:
    echo verbo.tiempo

    if verbo.tiempo == "presente":
      presente = true

    if verbo.tiempo == "preterito":
      preterito = true

  doAssert presente and preterito

  # Comprobamos ambiguedad por ausencia de tilde.
  let sinTilde = analizarVerbo(
    "llego",
    formas,
    reglasNormalizacion
  )

  doAssert sinTilde.len == 2

  # Una tilde explicita permite distinguir el tiempo.
  let conTilde = analizarVerbo(
    "llegó",
    formas,
    reglasNormalizacion
  )

  doAssert conTilde.len == 1
  doAssert conTilde[0].tiempo == "preterito"

  # Comprobamos el infinitivo.
  let infinitivo = analizarVerbo(
    "llegar",
    formas,
    reglasNormalizacion
  )

  doAssert infinitivo.len == 1
  doAssert infinitivo[0].tiempo == "infinitivo"

  # Evitamos conjugaciones regulares incorrectas.
  doAssert analizarVerbo(
    "llegé",
    formas,
    reglasNormalizacion
  ).len == 0

  # Una palabra no verbal.
  doAssert analizarVerbo(
    "agua",
    formas,
    reglasNormalizacion
  ).len == 0

  # Los verbos irregulares todavia no se generan.
  doAssert analizarVerbo(
    "quero",
    formas,
    reglasNormalizacion
  ).len == 0

  echo ""
  echo "Pruebas de morfologia regular: OK"


when isMainModule:
  main()