import std/[options, strutils]
import normalizador

type
  FichaNumero* = object
    grupo*: string
    valor*: Option[int]

proc buscarNumero*(
  palabra: string,
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): Option[FichaNumero] =
  let claveEntrada = crearClaveBusqueda(
    palabra,
    reglasNormalizacion
  )

  for regla in reglasNumericas:
    let partes = regla.clave.split('.')

    # Esperamos claves como: numero.simple.quince
    if partes.len != 3:
      continue

    if partes[0] != "numero" or partes[1] == "limite":
      continue

    let claveDiccionario = crearClaveBusqueda(
      partes[2],
      reglasNormalizacion
    )

    if claveEntrada == claveDiccionario:
      var valor = none(int)

      if regla.valor.len > 0:
        valor = some(parseInt(regla.valor))

      return some(FichaNumero(
        grupo: partes[1],
        valor: valor
      ))

  result = none(FichaNumero)


proc esUnidad(ficha: FichaNumero): bool =
  result = ficha.grupo == "unidad" or
    ficha.grupo == "unidad_ambigua"


proc convertirMenor100(
  fichas: openArray[FichaNumero]
): Option[int] =

  if fichas.len == 1:
    let ficha = fichas[0]

    if esUnidad(ficha) or
        ficha.grupo == "simple" or
        ficha.grupo == "decena":

      return ficha.valor

  if fichas.len == 3:
    if fichas[0].grupo == "decena" and
        fichas[1].grupo == "conector" and
        esUnidad(fichas[2]):

      return some(
        fichas[0].valor.get() +
        fichas[2].valor.get()
      )

  result = none(int)


proc convertirMenor1000(
  fichas: openArray[FichaNumero]
): Option[int] =

  if fichas.len == 0:
    return none(int)

  let primera = fichas[0]

  if primera.grupo == "centena_exacta":
    if fichas.len == 1:
      return primera.valor

    return none(int)

  if primera.grupo == "centena":
    let centena = primera.valor.get()

    if fichas.len == 1:
      # Ciento requiere una cantidad adicional.
      if centena == 100:
        return none(int)

      return some(centena)

    let resto = convertirMenor100(fichas[1 .. ^1])

    if resto.isSome:
      return some(centena + resto.get())

    return none(int)

  result = convertirMenor100(fichas)


proc convertirNumero*(
  texto: string,
  reglasNumericas: openArray[tuple[clave, valor: string]],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): Option[int] =

  let palabras = normalizarBasico(texto).splitWhitespace()

  if palabras.len == 0:
    return none(int)

  var fichas: seq[FichaNumero] = @[]

  for palabra in palabras:
    let ficha = buscarNumero(
      palabra,
      reglasNumericas,
      reglasNormalizacion
    )

    if ficha.isNone:
      return none(int)

    fichas.add(ficha.get())

  # Un y una pueden ser artículos.
  if fichas.len == 1:
    if fichas[0].grupo == "unidad_ambigua":
      return none(int)

    if fichas[0].grupo == "cero":
      return some(0)

  var posicionMil = -1

  for i, ficha in fichas:
    if ficha.grupo == "millar":

      if posicionMil != -1:
        return none(int)

      posicionMil = i

  var valor: int

  if posicionMil == -1:
    let cantidad = convertirMenor1000(fichas)

    if cantidad.isNone:
      return none(int)

    valor = cantidad.get()

  else:
    var miles = 1

    if posicionMil > 0:
      if posicionMil != 1:
        return none(int)

      if fichas[0].grupo != "unidad":
        return none(int)

      miles = fichas[0].valor.get()

      # Se utiliza mil, no uno mil.
      if miles < 2:
        return none(int)

    valor = miles * fichas[posicionMil].valor.get()

    if posicionMil < fichas.high:
      let resto = convertirMenor1000(
        fichas[posicionMil + 1 .. ^1]
      )

      if resto.isNone:
        return none(int)

      valor += resto.get()

  # Consultamos los límites definidos en SQLite.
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

  if valor < minimo.get() or valor > maximo.get():
    return none(int)

  result = some(valor)