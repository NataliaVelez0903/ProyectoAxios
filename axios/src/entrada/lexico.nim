import std/[unicode, strutils]

type
  TipoToken* = enum
    tkPalabra,
    tkNumero,
    tkSigno,
    tkDesconocido

  EstadoAFD = enum
    eInicio,
    ePalabra,
    eNumero,
    eSigno,
    eInvalido

  Token* = object
    tipo*: TipoToken
    lexema*: string
    inicio*: int
    fin*: int


proc esDigito(caracter: Rune): bool =
  let codigo = int(caracter)

  result = codigo >= ord('0') and
           codigo <= ord('9')


proc extraerSignos*(
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[string] =
  const prefijo = "normalizacion.signo."
  for regla in reglasNormalizacion:
    if regla.clave.startsWith(prefijo):
      let signo = regla.clave[prefijo.len .. ^1]
      if signo.len > 0 and signo notin result:
        result.add(signo)


proc esSigno(caracter: Rune, signos: openArray[string]): bool =
  let s = $caracter
  if signos.len > 0:
    return s in signos

  # Fallback de puntuacion estandar Unicode cuando se invoca tokenizar(texto) sin BD.
  let cp = int(caracter)
  result = cp in [0x00BF, 0x003F, 0x00A1, 0x0021, 0x002E, 0x002C, 0x003B, 0x003A, 0x002D]


proc transicion(
  estado: EstadoAFD,
  caracter: Rune,
  signos: openArray[string]
): EstadoAFD =

  case estado

  of eInicio:
    if caracter.isAlpha:
      return ePalabra

    if esDigito(caracter):
      return eNumero

    if esSigno(caracter, signos):
      return eSigno

  of ePalabra:
    if caracter.isAlpha:
      return ePalabra

    if esDigito(caracter):
      return eInvalido

  of eNumero:
    if esDigito(caracter):
      return eNumero

    if caracter.isAlpha:
      return eInvalido

  of eSigno:
    # Cada signo es un token unitario.
    return eInicio

  of eInvalido:
    if caracter.isAlpha or esDigito(caracter):
      return eInvalido

  result = eInicio


proc crearToken(
  caracteres: seq[Rune],
  tipo: TipoToken,
  inicio: int,
  fin: int
): Token =

  var lexema = ""

  for i in inicio ..< fin:
    lexema.add($caracteres[i])

  result = Token(
    tipo: tipo,
    lexema: lexema,
    inicio: inicio,
    fin: fin
  )


proc tokenizarConSignos*(
  texto: string,
  signos: openArray[string]
): seq[Token] =

  let caracteres = texto.toRunes()
  var i = 0

  while i < caracteres.len:

    let caracter = caracteres[i]

    # Los espacios no generan tokens.
    if caracter.isWhiteSpace:
      inc i
      continue

    let inicio = i
    var estado = transicion(eInicio, caracter, signos)

    # Caracter desconocido.
    if estado == eInicio:
      inc i

      result.add(crearToken(
        caracteres,
        tkDesconocido,
        inicio,
        i
      ))

      continue

    inc i

    # Recorremos el automata hasta encontrar
    # el final del token.
    while i < caracteres.len:

      let siguiente = transicion(
        estado,
        caracteres[i],
        signos
      )

      if siguiente == eInicio:
        break

      estado = siguiente
      inc i

    var tipo: TipoToken

    case estado

    of ePalabra:
      tipo = tkPalabra

    of eNumero:
      tipo = tkNumero

    of eSigno:
      tipo = tkSigno

    else:
      tipo = tkDesconocido

    result.add(crearToken(
      caracteres,
      tipo,
      inicio,
      i
    ))


proc tokenizar*(
  texto: string,
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[Token] =
  let signos = extraerSignos(reglasNormalizacion)
  result = tokenizarConSignos(texto, signos)


proc tokenizar*(texto: string): seq[Token] =
  result = tokenizarConSignos(texto, @[])
