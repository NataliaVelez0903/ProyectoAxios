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


proc tieneReglasTolerancia(
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): bool =
  for regla in reglasNormalizacion:
    if regla.clave.startsWith("normalizacion.tolerancia."):
      return true
  result = false


proc construirVocabulario*(
  palabras: openArray[string],
  reglasNumericas: openArray[tuple[clave, valor: string]]
): seq[string] =

  # Agregamos las palabras del diccionario (incluyendo componentes de entradas multipalabra).
  for palabra in palabras:
    let forma = normalizarBasico(palabra)
    let tokens = tokenizar(forma)

    for token in tokens:
      if token.tipo == tkPalabra:
        if token.lexema notin result:
          result.add(token.lexema)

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

  # 1. Coincidencia exacta: nunca altera una palabra valida.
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

  # 2. Coincidencias por equivalencia sin tildes.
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

  # 3. Coincidencias por tolerancia configurada en BD (ej. ausencia de enye: ano -> anio).
  if tieneReglasTolerancia(reglasNormalizacion):
    let claveTolEntrada = crearClaveTolerante(
      entrada,
      reglasNormalizacion
    )

    var mejorTol = high(int)

    for forma in vocabulario:
      let claveTolForma = crearClaveTolerante(
        forma,
        reglasNormalizacion
      )

      if claveTolForma == claveTolEntrada:
        let dist = distanciaLevenshtein(entrada, normalizarBasico(forma))
        if dist < mejorTol:
          mejorTol = dist
          result.candidatos = @[forma]
        elif dist == mejorTol:
          if forma notin result.candidatos:
            result.candidatos.add(forma)

    if result.candidatos.len > 0:
      result.distancia = mejorTol
      result.candidatos.sort()
      if result.candidatos.len == 1:
        result.estado = ecSugerida
      else:
        result.estado = ecAmbigua
      return

  # 4. Distancia de Levenshtein con umbral conservador.
  let longitud = unicode.runeLen(entrada)

  var limite = 0

  if longitud >= 8:
    limite = 2
  elif longitud >= 4:
    limite = 1

  if limite == 0:
    return

  var mejorDistancia = limite + 1

  for forma in vocabulario:
    let clave = crearClaveTolerante(
      forma,
      reglasNormalizacion
    )

    let claveBase = crearClaveTolerante(
      entrada,
      reglasNormalizacion
    )

    let distancia = distanciaLevenshtein(
      claveBase,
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
