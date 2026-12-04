import std/os
import base_datos
import morfologia

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_morfologia_irregular <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(
    db,
    "morfologia-2"
  )

  let reglas = cargarReglasMorfologicas(
    db,
    versionId
  )

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let formas = generarFormasVerbales(reglas)

  doAssert reglas.len == 252
  doAssert formas.len == 300

  echo "Reglas morfologicas: ", reglas.len
  echo "Registros verbales: ", formas.len

  let casos = [
    ("quiero", "querer", 1, "singular", "presente"),
    ("quisieron", "querer", 3, "plural", "preterito"),
    ("querrán", "querer", 3, "plural", "futuro"),
    ("estoy", "estar", 1, "singular", "presente"),
    ("estuvieron", "estar", 3, "plural", "preterito"),
    ("vengo", "venir", 1, "singular", "presente"),
    ("vendrán", "venir", 3, "plural", "futuro"),
    ("vendran", "venir", 3, "plural", "futuro"),
    ("soy", "ser", 1, "singular", "presente"),
    ("somos", "ser", 1, "plural", "presente"),
    ("veo", "ver", 1, "singular", "presente"),
    ("vio", "ver", 3, "singular", "preterito"),
    ("voy", "ir", 1, "singular", "presente"),
    ("van", "ir", 3, "plural", "presente"),
    ("envío", "enviar", 1, "singular", "presente"),
    ("envió", "enviar", 3, "singular", "preterito"),
    ("llegaron", "llegar", 3, "plural", "preterito")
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

      if verbo.infinitivo == caso[1] and
         verbo.persona == caso[2] and
         verbo.numero == caso[3] and
         verbo.tiempo == caso[4]:

        encontrada = true

    doAssert encontrada,
      "Interpretacion incorrecta: " & caso[0]

  # Ambiguedad entre ser e ir.
  let fui = analizarVerbo(
    "fui",
    formas,
    reglasNormalizacion
  )

  doAssert fui.len == 2

  var esSer = false
  var esIr = false

  for verbo in fui:

    if verbo.infinitivo == "ser":
      esSer = true

    if verbo.infinitivo == "ir":
      esIr = true

  doAssert esSer and esIr

  # Ambiguedad por ausencia de tilde.
  let envio = analizarVerbo(
    "envio",
    formas,
    reglasNormalizacion
  )

  doAssert envio.len == 2

  # Evitar conjugaciones incorrectas.
  doAssert analizarVerbo(
    "quero",
    formas,
    reglasNormalizacion
  ).len == 0

  doAssert analizarVerbo(
    "veno",
    formas,
    reglasNormalizacion
  ).len == 0

  doAssert analizarVerbo(
    "esto",
    formas,
    reglasNormalizacion
  ).len == 0

  # Palabra no verbal.
  doAssert analizarVerbo(
    "agua",
    formas,
    reglasNormalizacion
  ).len == 0

  echo ""
  echo "Pruebas de morfologia irregular: OK"


when isMainModule:
  main()