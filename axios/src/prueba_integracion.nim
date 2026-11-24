import std/[os, options]
import base_datos
import analisis_palabras
import corrector

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_integracion <ruta_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(
    db,
    "morfologia-3"
  )

  let reglasNormalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let reglasNumericas = cargarReglasNumericas(
    db,
    versionId
  )

  let reglasMorfologicas = cargarReglasMorfologicas(
    db,
    versionId
  )

  let vocabulario = cargarVocabularioEspanol(
    db,
    versionId
  )

  let casos = [
    "¿Cuándo van a llegar treinta y dos?",
    "Ellos llegaron",
    "Nosotros hablamos",
    "Yo fui",
    "envio",
    "aguat",
    "llegn",
    "Tenemos una nave",
    "xyz"
  ]

  for texto in casos:

    let analisis = analizarTexto(
      texto,
      vocabulario,
      reglasNormalizacion,
      reglasNumericas,
      reglasMorfologicas
    )

    echo ""
    echo "===================================="
    echo "Original: ", analisis.original
    echo "Normalizado: ", analisis.normalizado

    echo ""
    echo "TOKENS"

    for token in analisis.tokens:

      echo token.lexema,
           " | ", token.tipo,
           " | Inicio: ", token.inicio,
           " | Fin: ", token.fin

    echo ""
    echo "NUMEROS"

    for numero in analisis.numeros:

      echo numero.texto,
           " | Estado: ", numero.estado,
           " | Valor: ", numero.valor

    echo ""
    echo "CORRECCIONES Y MORFOLOGIA"

    for palabra in analisis.palabras:

      echo ""
      echo "Palabra: ", palabra.token.lexema
      echo "Estado: ", palabra.correccion.estado
      echo "Candidatos: ", palabra.correccion.candidatos

      for verbo in palabra.interpretaciones:

        echo "  Infinitivo: ", verbo.infinitivo
        echo "  Raiz: ", verbo.raiz
        echo "  Persona: ", verbo.persona
        echo "  Numero: ", verbo.numero
        echo "  Tiempo: ", verbo.tiempo

    echo ""
    echo "PERIFRASIS"

    for construccion in analisis.perifrasis:

      echo "Expresion: ", construccion.texto
      echo "Principal: ", construccion.principal.infinitivo
      echo "Persona: ", construccion.persona
      echo "Numero: ", construccion.numero
      echo "Tiempo: ", construccion.tiempo

  # Prueba de todos los modulos en una oracion.
  let completa = analizarTexto(
    "¿Cuándo van a llegar treinta y dos?",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert completa.original ==
    "¿Cuándo van a llegar treinta y dos?"

  doAssert completa.tokens.len == 9
  doAssert completa.numeros.len == 1
  doAssert completa.numeros[0].valor.isSome
  doAssert completa.numeros[0].valor.get() == 32

  doAssert completa.perifrasis.len == 1
  doAssert completa.perifrasis[0].principal.infinitivo ==
    "llegar"

  doAssert completa.perifrasis[0].persona == 3
  doAssert completa.perifrasis[0].numero == "plural"

  # Verificar que el verbo y el enlace sean validos.
  for palabra in completa.palabras:

    if palabra.token.lexema in ["van", "a", "llegar"]:

      doAssert palabra.correccion.estado == ecValida

  # Una conjugacion valida no se debe corregir.
  let valida = analizarTexto(
    "llegaron",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert valida.palabras.len == 1
  doAssert valida.palabras[0].correccion.estado == ecValida
  doAssert valida.palabras[0].interpretaciones.len == 1

  doAssert valida.palabras[0].interpretaciones[0].tiempo ==
    "preterito"

  # Conservar la ambiguedad de hablamos.
  let hablamos = analizarTexto(
    "hablamos",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert hablamos.palabras[0].correccion.estado == ecValida
  doAssert hablamos.palabras[0].interpretaciones.len == 2

  # Conservar las interpretaciones de ser e ir.
  let fui = analizarTexto(
    "fui",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert fui.palabras[0].correccion.estado == ecValida
  doAssert fui.palabras[0].interpretaciones.len == 2

  # Ambiguedad por falta de tilde.
  let envio = analizarTexto(
    "envio",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert envio.palabras[0].correccion.estado == ecAmbigua
  doAssert envio.palabras[0].interpretaciones.len == 2

  # Sugerencia ortografica.
  let error = analizarTexto(
    "aguat",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert "agua" in error.palabras[0].correccion.candidatos

  # Sugerencia de una conjugacion verbal.
  let errorVerbal = analizarTexto(
    "llegn",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert "llegan" in
    errorVerbal.palabras[0].correccion.candidatos

  # Verificar que el texto no se modifique automaticamente.
  doAssert errorVerbal.tokens[0].lexema == "llegn"

  # Entrada vacia.
  let vacia = analizarTexto(
    "",
    vocabulario,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas
  )

  doAssert vacia.tokens.len == 0
  doAssert vacia.palabras.len == 0
  doAssert vacia.numeros.len == 0
  doAssert vacia.perifrasis.len == 0

  echo ""
  echo "Pruebas de integracion: OK"


when isMainModule:
  main()