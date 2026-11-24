import normalizador
import lexico
import numeros_en_texto
import corrector
import morfologia
import perifrasis

type
  AnalisisPalabra* = object
    indiceToken*: int
    token*: Token
    correccion*: ResultadoCorreccion
    interpretaciones*: seq[InterpretacionVerbal]

  ResultadoAnalisis* = object
    original*: string
    normalizado*: string
    tokens*: seq[Token]
    numeros*: seq[NumeroEnTexto]
    palabras*: seq[AnalisisPalabra]
    perifrasis*: seq[InterpretacionPerifrasis]


proc construirVocabularioCompleto*(
  palabras: openArray[string],
  reglasNumericas: openArray[tuple[clave, valor: string]],
  formasVerbales: openArray[InterpretacionVerbal],
  reglasMorfologicas: openArray[tuple[clave, valor: string]]
): seq[string] =

  # Vocabulario original y numerico.
  result = construirVocabulario(
    palabras,
    reglasNumericas
  )

  # Incorporar las conjugaciones verbales.
  for verbo in formasVerbales:

    if verbo.forma notin result:
      result.add(verbo.forma)

  # Incorporar el enlace de las perifrases.
  for regla in reglasMorfologicas:

    if regla.clave ==
       "morfologia.perifrasis.ir_a_infinitivo.enlace":

      if regla.valor notin result:
        result.add(regla.valor)


proc analizarTexto*(
  texto: string,
  palabras: openArray[string],
  reglasNormalizacion: openArray[tuple[clave, valor: string]],
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasMorfologicas: openArray[tuple[clave, valor: string]]
): ResultadoAnalisis =

  # Conservar el texto original.
  result.original = texto

  # Normalizar la entrada.
  result.normalizado = normalizar(
    texto,
    reglasNormalizacion
  )

  # Generar los tokens.
  result.tokens = tokenizar(
    result.normalizado
  )

  # Reconocer cantidades numericas.
  result.numeros = analizarNumeros(
    result.tokens,
    reglasNumericas,
    reglasNormalizacion
  )

  # Generar las formas verbales.
  let formasVerbales = generarFormasVerbales(
    reglasMorfologicas
  )

  # Construir el vocabulario del corrector.
  let vocabulario = construirVocabularioCompleto(
    palabras,
    reglasNumericas,
    formasVerbales,
    reglasMorfologicas
  )

  # Analizar cada palabra.
  for i, token in result.tokens:

    if token.tipo != tkPalabra:
      continue

    let correccion = evaluarPalabra(
      token.lexema,
      vocabulario,
      reglasNormalizacion
    )

    let interpretaciones = analizarVerbo(
      token.lexema,
      formasVerbales,
      reglasNormalizacion
    )

    result.palabras.add(AnalisisPalabra(
      indiceToken: i,
      token: token,
      correccion: correccion,
      interpretaciones: interpretaciones
    ))

  # Reconocer construcciones verbales.
  result.perifrasis = analizarPerifrasis(
    result.tokens,
    formasVerbales,
    reglasMorfologicas,
    reglasNormalizacion
  )