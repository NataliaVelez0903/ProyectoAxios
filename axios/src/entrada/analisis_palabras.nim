import std/[strutils, unicode, algorithm]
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


proc esVocalEspanol(r: Rune): bool =
  let s = $r
  s in ["a", "e", "i", "o", "u", "á", "é", "í", "ó", "ú", "ü"]


proc pluralizarPalabra(
  palabra: string,
  reglasSintaxis: openArray[tuple[clave, valor: string]]
): string =
  let limpia = normalizarBasico(palabra)
  let runes = limpia.toRunes()
  if runes.len == 0:
    return ""

  let ultima = runes[^1]

  # Reglas de plural almacenadas en SQLite: sintaxis.plural.regla.<sufijo> = <raiz_final>
  for regla in reglasSintaxis:
    if regla.clave.startsWith("sintaxis.plural.regla."):
      let sufijo = regla.clave["sintaxis.plural.regla.".len .. ^1]
      if regla.valor.len > 0 and limpia.endsWith(regla.valor):
        let prefijo = limpia[0 ..< limpia.len - regla.valor.len]
        return prefijo & sufijo

  if esVocalEspanol(ultima):
    for regla in reglasSintaxis:
      if regla.clave == "sintaxis.plural.regla.s":
        return limpia & "s"
  else:
    for regla in reglasSintaxis:
      if regla.clave == "sintaxis.plural.regla.es":
        return limpia & "es"

  result = ""


proc agregarPalabraUnica(lista: var seq[string], palabra: string) =
  let limpia = normalizarBasico(palabra)
  if limpia.len > 0 and limpia notin lista:
    lista.add(limpia)


proc construirVocabularioCompleto*(
  palabras: openArray[string],
  reglasNumericas: openArray[tuple[clave, valor: string]],
  formasVerbales: openArray[InterpretacionVerbal],
  reglasMorfologicas: openArray[tuple[clave, valor: string]],
  reglasSintaxis: openArray[tuple[clave, valor: string]] = @[],
  sustantivos: openArray[string] = @[]
): seq[string] =

  # Vocabulario original (incluyendo componentes multipalabra como "ser vivo") y numerico.
  result = construirVocabulario(
    palabras,
    reglasNumericas
  )

  # Incorporar las conjugaciones verbales generadas desde SQLite.
  for verbo in formasVerbales:
    agregarPalabraUnica(result, verbo.forma)

  # Incorporar el enlace de las perifrasis desde SQLite.
  for regla in reglasMorfologicas:
    if regla.clave == "morfologia.perifrasis.ir_a_infinitivo.enlace":
      agregarPalabraUnica(result, regla.valor)

  # Incorporar articulos, preposiciones, negaciones, posesivos, cliticos y adverbios desde SQLite.
  for regla in reglasSintaxis:
    let partes = regla.clave.split('.')
    if partes.len == 3 and partes[0] == "sintaxis" and
       partes[1] in ["articulo", "preposicion", "negacion", "posesivo", "clitico"]:
      agregarPalabraUnica(result, partes[2])
    elif partes.len == 4 and partes[0] == "sintaxis" and partes[1] == "adverbio":
      agregarPalabraUnica(result, partes[3])

  # Incorporar plurales de sustantivos documentados segun las reglas de SQLite.
  if reglasSintaxis.len > 0:
    for sustantivo in sustantivos:
      let partes = unicode.splitWhitespace(normalizarBasico(sustantivo))
      for parte in partes:
        agregarPalabraUnica(result, parte)
        let plural = pluralizarPalabra(parte, reglasSintaxis)
        if plural.len > 0:
          agregarPalabraUnica(result, plural)

  result.sort()


proc analizarTexto*(
  texto: string,
  palabras: openArray[string],
  reglasNormalizacion: openArray[tuple[clave, valor: string]],
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasMorfologicas: openArray[tuple[clave, valor: string]],
  reglasSintaxis: openArray[tuple[clave, valor: string]] = @[],
  verbosDiccionario: openArray[string] = @[],
  sustantivos: openArray[string] = @[]
): ResultadoAnalisis =

  # Conservar el texto original.
  result.original = texto

  # Normalizar la entrada (minusculas, espacios, miles con punto, signos).
  result.normalizado = normalizar(
    texto,
    reglasNormalizacion
  )

  # Generar los tokens con AFD manual usando los signos de SQLite.
  result.tokens = tokenizar(
    result.normalizado,
    reglasNormalizacion
  )

  # Reconocer cantidades numericas.
  result.numeros = analizarNumeros(
    result.tokens,
    reglasNumericas,
    reglasNormalizacion
  )

  # Generar las formas verbales desde SQLite (regulares derivadas + explicitas).
  let formasVerbales = generarFormasVerbales(
    reglasMorfologicas,
    verbosDiccionario
  )

  # Construir el vocabulario completo del corrector desde SQLite.
  let vocabulario = construirVocabularioCompleto(
    palabras,
    reglasNumericas,
    formasVerbales,
    reglasMorfologicas,
    reglasSintaxis,
    sustantivos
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

  # Reconocer construcciones verbales perifrasticas.
  result.perifrasis = analizarPerifrasis(
    result.tokens,
    formasVerbales,
    reglasMorfologicas,
    reglasNormalizacion
  )
