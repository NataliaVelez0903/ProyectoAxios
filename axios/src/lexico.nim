import std/unicode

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


proc esSigno(caracter: Rune): bool =
  result = $caracter in [
    "¿", "?", "¡", "!",
    ".", ",", ";", ":", "-"
  ]


proc transicion(
  estado: EstadoAFD,
  caracter: Rune
): EstadoAFD =

  case estado

  of eInicio:
    if caracter.isAlpha:
      return ePalabra

    if esDigito(caracter):
      return eNumero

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


proc tokenizar*(texto: string): seq[Token] =

  let caracteres = texto.toRunes()
  var i = 0

  while i < caracteres.len:

    let caracter = caracteres[i]

    # Los espacios no generan tokens.
    if caracter.isWhiteSpace:
      inc i
      continue

    let inicio = i

    # Los signos generan tokens individuales.
    if esSigno(caracter):
      inc i

      result.add(crearToken(
        caracteres,
        tkSigno,
        inicio,
        i
      ))

      continue

    var estado = transicion(eInicio, caracter)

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
        caracteres[i]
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

    else:
      tipo = tkDesconocido

    result.add(crearToken(
      caracteres,
      tipo,
      inicio,
      i
    ))