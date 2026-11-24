import std/[unicode, strutils]

proc normalizarBasico*(texto: string): string =
  let minusculas = unicode.toLower(texto)

  var palabras: seq[string] = @[]

  for fragmento in unicode.splitWhitespace(minusculas):
    if fragmento.len > 0:
      palabras.add(fragmento)

  result = strutils.join(palabras, " ")