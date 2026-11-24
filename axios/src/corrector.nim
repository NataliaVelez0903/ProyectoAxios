import std/[unicode, strutils, algorithm]
import normalizador
import levenshtein
import lexico

type
  EstadoCorreccion* = enum
    ecValida,
    ecEquivalente,
    ecSugerida,
    ecAmbigua,
    ecDesconocida

  ResultadoCorreccion* = object
    original*: string
    candidatos*: seq[string]
    distancia*: int
    estado*: EstadoCorreccion


proc construirVocabulario*(
  palabras: openArray[string],
  reglasNumericas: openArray[tuple[clave, valor: string]]
): seq[string] =

  # Agregamos las palabras del diccionario.
  for palabra in palabras:

    let forma = normalizarBasico(palabra)
    let tokens = tokenizar(forma)

    if tokens.len == 1:
      if tokens[0].tipo == tkPalabra:
        if tokens[0].lexema == forma:
          if forma notin result:
            result.add(forma)

  # Agregamos el vocabulario numerico.
  for regla in reglasNumericas:

    let partes = strutils.split(regla.clave, '.')

    if partes.len == 3:
      if partes[0] == "numero" and partes[1] != "limite":

        let palabra = partes[2]

        if palabra notin result:
          result.add(palabra)

  result.sort()


proc evaluarPalabra*(
  palabra: string,
  vocabulario: openArray[string],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): ResultadoCorreccion =

  result.original = palabra
  result.distancia = -1
  result.estado = ecDesconocida

  let entrada = normalizarBasico(palabra)

  # Primero buscamos una coincidencia exacta.
  for forma in vocabulario:

    if entrada == normalizarBasico(forma):

      result.candidatos = @[forma]
      result.distancia = 0
      result.estado = ecValida

      return

  let claveEntrada = crearClaveBusqueda(
    entrada,
    reglasNormalizacion
  )

  # Buscamos coincidencias sin tildes.
  for forma in vocabulario:

    let clave = crearClaveBusqueda(
      forma,
      reglasNormalizacion
    )

    if clave == claveEntrada:
      if forma notin result.candidatos:
        result.candidatos.add(forma)

  if result.candidatos.len > 0:

    result.distancia = 0

    if result.candidatos.len == 1:
      result.estado = ecEquivalente
    else:
      result.estado = ecAmbigua

    result.candidatos.sort()

    return

  # Definimos una distancia maxima conservadora.
  let longitud = unicode.runeLen(entrada)

  var limite = 0

  if longitud >= 8:
    limite = 2
  elif longitud >= 4:
    limite = 1

  # No sugerimos cambios en palabras muy cortas.
  if limite == 0:
    return

  var mejorDistancia = limite + 1

  for forma in vocabulario:

    let clave = crearClaveBusqueda(
      forma,
      reglasNormalizacion
    )

    let distancia = distanciaLevenshtein(
      claveEntrada,
      clave
    )

    if distancia > limite:
      continue

    if distancia < mejorDistancia:

      mejorDistancia = distancia
      result.candidatos = @[forma]

    elif distancia == mejorDistancia:

      if forma notin result.candidatos:
        result.candidatos.add(forma)

  if result.candidatos.len == 0:
    return

  result.distancia = mejorDistancia
  result.candidatos.sort()

  if result.candidatos.len == 1:
    result.estado = ecSugerida
  else:
    result.estado = ecAmbigua