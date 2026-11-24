import std/[unicode, strutils]

proc normalizarBasico*(texto: string): string =
  let minusculas = unicode.toLower(texto)

  var palabras: seq[string] = @[]

  for fragmento in unicode.splitWhitespace(minusculas):
    if fragmento.len > 0:
      palabras.add(fragmento)

  result = strutils.join(palabras, " ")

proc normalizar*(
  texto: string,
  reglas: openArray[tuple[clave, valor: string]]
): string =
  const prefijo = "normalizacion.signo."

  result = normalizarBasico(texto)

  for regla in reglas:
    if regla.clave.startsWith(prefijo):
      let signo = regla.clave[prefijo.len .. ^1]

      if signo.len == 0:
        raise newException(
          ValueError,
          "Regla de signo sin simbolo"
        )

      result = result.replace(
        signo,
        " " & regla.valor & " "
      )

  result = normalizarBasico(result)

proc crearClaveBusqueda*(
  texto: string,
  reglas: openArray[tuple[clave, valor: string]]
): string =
  const prefijo = "normalizacion.busqueda."

  result = normalizarBasico(texto)

  for regla in reglas:
    if regla.clave.startsWith(prefijo):
      let origen = regla.clave[prefijo.len .. ^1]

      if origen.len == 0:
        raise newException(
          ValueError,
          "Regla de busqueda sin caracter de origen"
        )

      result = result.replace(origen, regla.valor)