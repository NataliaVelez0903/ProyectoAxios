import std/[options, strutils]
import lexico
import numeros

type
  EstadoNumero* = enum
    enValido,
    enAmbiguo,
    enNoConvertido

  NumeroEnTexto* = object
    texto*: string
    valor*: Option[int]
    estado*: EstadoNumero
    inicio*: int
    fin*: int
    desdeToken*: int
    hastaToken*: int


proc analizarNumeros*(
  tokens: openArray[Token],
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[NumeroEnTexto] =

  var minimo = none(int)
  var maximo = none(int)

  for regla in reglasNumericas:
    case regla.clave
    of "numero.limite.minimo":
      minimo = some(parseInt(regla.valor))
    of "numero.limite.maximo":
      maximo = some(parseInt(regla.valor))
    else:
      discard

  if minimo.isNone or maximo.isNone:
    raise newException(
      ValueError,
      "No se encontraron los limites numericos"
    )

  var fichas = newSeq[Option[FichaNumero]](tokens.len)

  for i, token in tokens:
    if token.tipo == tkPalabra:
      fichas[i] = buscarNumero(
        token.lexema,
        reglasNumericas,
        reglasNormalizacion
      )

  var i = 0

  while i < tokens.len:

    # Numeros escritos con digitos.
    if tokens[i].tipo == tkNumero:

      var valor = none(int)

      try:
        let cantidad = parseInt(tokens[i].lexema)

        if cantidad >= minimo.get() and
           cantidad <= maximo.get():

          valor = some(cantidad)

      except ValueError:
        discard

      let estado =
        if valor.isSome:
          enValido
        else:
          enNoConvertido

      result.add(NumeroEnTexto(
        texto: tokens[i].lexema,
        valor: valor,
        estado: estado,
        inicio: tokens[i].inicio,
        fin: tokens[i].fin,
        desdeToken: i,
        hastaToken: i + 1
      ))

      inc i
      continue

    # Ignorar palabras no numericas.
    if fichas[i].isNone:
      inc i
      continue

    # Ignorar conectores aislados.
    if fichas[i].get().grupo == "conector":
      inc i
      continue

    var j = i + 1

    # Buscar palabras numericas consecutivas.
    while j < tokens.len:

      if fichas[j].isNone:
        break

      if fichas[j].get().grupo == "conector":

        if fichas[j - 1].get().grupo != "decena":
          break

        if j + 1 >= tokens.len:
          break

        if fichas[j + 1].isNone:
          break

        if fichas[j + 1].get().grupo == "conector":
          break

      inc j

    var palabras: seq[string] = @[]
    var ambiguo = false

    for k in i ..< j:
      palabras.add(tokens[k].lexema)

      if fichas[k].get().grupo == "unidad_ambigua":
        ambiguo = true

    let texto = palabras.join(" ")

    var valor = convertirNumero(
      texto,
      reglasNumericas,
      reglasNormalizacion
    )

    var estado = enNoConvertido

    if valor.isSome:
      if ambiguo:
        estado = enAmbiguo
      else:
        estado = enValido

    elif j == i + 1 and ambiguo:
      valor = fichas[i].get().valor
      estado = enAmbiguo

    result.add(NumeroEnTexto(
      texto: texto,
      valor: valor,
      estado: estado,
      inicio: tokens[i].inicio,
      fin: tokens[j - 1].fin,
      desdeToken: i,
      hastaToken: j
    ))

    i = j