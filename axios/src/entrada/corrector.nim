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

  # Agregar las palabras del diccionario,
  # incluyendo componentes de entradas multipalabra.
  for palabra in palabras:

    let forma = normalizarBasico(palabra)
    let tokens = tokenizar(forma)

    for token in tokens:

      if token.tipo == tkPalabra:

        if token.lexema notin result:
          result.add(token.lexema)

  # Agregar el vocabulario numerico.
  for regla in reglasNumericas:

    let partes = strutils.split(regla.clave, '.')

    if partes.len == 3:

      if partes[0] == "numero" and partes[1] != "limite":

        let palabra = partes[2]

        if palabra notin result:
          result.add(palabra)

  result.sort()


proc parametroCorrector*(
  reglas: openArray[tuple[clave, valor: string]],
  clave: string,
  valorHistorico: int
): int =

  # Recuperar el parametro configurado en SQLite.
  for regla in reglas:

    if regla.clave == clave:
      return parseInt(regla.valor)

  # Compatibilidad con versiones anteriores del conocimiento.
  result = valorHistorico


proc evaluarPalabra*(
  palabra: string,
  vocabulario: openArray[string],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): ResultadoCorreccion =

  result.original = palabra
  result.distancia = -1
  result.estado = ecDesconocida

  let entrada = normalizarBasico(palabra)

  # ==========================================================
  # 1. COINCIDENCIA EXACTA
  # ==========================================================

  # Nunca modificar una palabra valida.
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

  # ==========================================================
  # 2. EQUIVALENCIAS ORTOGRAFICAS SIN TILDES
  # ==========================================================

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

  # ==========================================================
  # 3. TOLERANCIA ORTOGRAFICA CONFIGURADA EN SQLITE
  # ==========================================================

  # Ejemplo: ausencia de enye.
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

        let dist = distanciaLevenshtein(
          entrada,
          normalizarBasico(forma)
        )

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

  # ==========================================================
  # 4. DISTANCIA DE LEVENSHTEIN CONFIGURABLE DESDE SQLITE
  # ==========================================================

  let longitud = unicode.runeLen(entrada)

  # Recuperar los parametros de la version del conocimiento.

  let longitudMinima = parametroCorrector(
    reglasNormalizacion,
    "normalizacion.corrector.longitud_minima",
    4
  )

  let longitudExtendida = parametroCorrector(
    reglasNormalizacion,
    "normalizacion.corrector.longitud_extendida",
    8
  )

  let distanciaBasica = parametroCorrector(
    reglasNormalizacion,
    "normalizacion.corrector.distancia_basica",
    1
  )

  let distanciaExtendida = parametroCorrector(
    reglasNormalizacion,
    "normalizacion.corrector.distancia_extendida",
    2
  )

  # Validar la configuracion recuperada desde SQLite.
  if longitudMinima <= 0 or
     longitudExtendida <= longitudMinima or
     distanciaBasica < 0 or
     distanciaExtendida < distanciaBasica:

    raise newException(
      ValueError,
      "Configuracion invalida del corrector en SQLite"
    )

  # Determinar el limite de distancia permitido.
  var limite = 0

  if longitud >= longitudExtendida:

    limite = distanciaExtendida

  elif longitud >= longitudMinima:

    limite = distanciaBasica

  # Si no se permiten correcciones, conservar la entrada.
  if limite == 0:
    return

  var mejorDistancia = limite + 1

  # Calcular una sola vez la clave tolerante de la entrada.
  let claveBase = crearClaveTolerante(
    entrada,
    reglasNormalizacion
  )

  # Buscar los candidatos mas cercanos del vocabulario.
  for forma in vocabulario:

    let clave = crearClaveTolerante(
      forma,
      reglasNormalizacion
    )

    let distancia = distanciaLevenshtein(
      claveBase,
      clave
    )

    # Descartar candidatos fuera del umbral permitido.
    if distancia > limite:
      continue

    # Guardar el candidato con menor distancia.
    if distancia < mejorDistancia:

      mejorDistancia = distancia
      result.candidatos = @[forma]

    # Conservar todos los candidatos empatados.
    elif distancia == mejorDistancia:

      if forma notin result.candidatos:
        result.candidatos.add(forma)

  # No se encontraron candidatos aceptables.
  if result.candidatos.len == 0:
    return

  # Registrar el resultado de la evaluacion.
  result.distancia = mejorDistancia
  result.candidatos.sort()

  # Diferenciar una sugerencia unica de una ambiguedad.
  if result.candidatos.len == 1:

    result.estado = ecSugerida

  else:

    result.estado = ecAmbigua