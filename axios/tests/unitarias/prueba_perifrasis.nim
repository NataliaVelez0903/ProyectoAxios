import std/os
import base_datos
import lexico
import normalizador
import morfologia
import perifrasis

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_perifrasis <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(
    db,
    "morfologia-3"
  )

  let reglasMorfologicas = cargarReglasMorfologicas(
    db,
    versionId
  )

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let formas = generarFormasVerbales(
    reglasMorfologicas
  )

  doAssert reglasMorfologicas.len == 256
  doAssert formas.len == 300

  let casos = [
    ("voy a llegar", "llegar", 1, "singular",
      "futuro_perifrastico"),

    ("vas a hablar", "hablar", 2, "singular",
      "futuro_perifrastico"),

    ("va a enviar", "enviar", 3, "singular",
      "futuro_perifrastico"),

    ("vamos a escuchar", "escuchar", 1, "plural",
      "futuro_perifrastico"),

    ("van a venir", "venir", 3, "plural",
      "futuro_perifrastico"),

    ("van a llegar", "llegar", 3, "plural",
      "futuro_perifrastico"),

    ("iban a llegar", "llegar", 3, "plural",
      "prospectivo_pasado")
  ]

  for caso in casos:

    let texto = normalizar(
      caso[0],
      reglasNormalizacion
    )

    let tokens = tokenizar(texto)

    let interpretaciones = analizarPerifrasis(
      tokens,
      formas,
      reglasMorfologicas,
      reglasNormalizacion
    )

    doAssert interpretaciones.len == 1, caso[0]

    let interpretacion = interpretaciones[0]

    doAssert interpretacion.principal.infinitivo == caso[1]
    doAssert interpretacion.persona == caso[2]
    doAssert interpretacion.numero == caso[3]
    doAssert interpretacion.tiempo == caso[4]
    doAssert interpretacion.requiereContexto

    echo ""
    echo "Expresion: ", interpretacion.texto
    echo "Auxiliar: ", interpretacion.auxiliar.infinitivo
    echo "Principal: ", interpretacion.principal.infinitivo
    echo "Raiz: ", interpretacion.principal.raiz
    echo "Persona: ", interpretacion.persona
    echo "Numero: ", interpretacion.numero
    echo "Tiempo: ", interpretacion.tiempo

  # Verificar posiciones dentro de una oracion.
  let posiciones = analizarPerifrasis(
    tokenizar("ellos van a llegar"),
    formas,
    reglasMorfologicas,
    reglasNormalizacion
  )

  doAssert posiciones.len == 1
  doAssert posiciones[0].inicio == 6
  doAssert posiciones[0].fin == 18
  doAssert posiciones[0].desdeToken == 1
  doAssert posiciones[0].hastaToken == 4

  # Expresiones que no cumplen el patron.
  let otrosCasos = [
    "",
    "van",
    "van a",
    "van a la nave",
    "van a llegaron",
    "van llegar",
    "quieren hablar"
  ]

  for texto in otrosCasos:

    let interpretaciones = analizarPerifrasis(
      tokenizar(texto),
      formas,
      reglasMorfologicas,
      reglasNormalizacion
    )

    doAssert interpretaciones.len == 0, texto

  # Varias construcciones en una misma oracion.
  let multiples = analizarPerifrasis(
    tokenizar("van a llegar y van a ver"),
    formas,
    reglasMorfologicas,
    reglasNormalizacion
  )

  doAssert multiples.len == 2

  echo ""
  echo "Pruebas de perifrasis verbales: OK"


when isMainModule:
  main()