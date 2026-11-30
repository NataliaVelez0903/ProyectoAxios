import std/[unicode, strutils]

proc esDigitoAscii(r: Rune): bool =
  let c = int(r)
  c >= ord('0') and c <= ord('9')

proc colapsarSeparadorMiles(texto: string, separador: string): string =
  let sepRunes = separador.toRunes()
  if sepRunes.len != 1:
    return texto

  let sep = sepRunes[0]
  let runes = texto.toRunes()
  var i = 0

  while i < runes.len:
    let prevEsAlnum = i > 0 and (runes[i - 1].isAlpha or esDigitoAscii(runes[i - 1]))

    if not prevEsAlnum and esDigitoAscii(runes[i]):
      var j = i
      var primerosDigitos = 0
      while j < runes.len and esDigitoAscii(runes[j]):
        inc j
        inc primerosDigitos

      # Patrón de miles: 1..3 dígitos seguidos de uno o más bloques "<sep>DDD"
      if primerosDigitos >= 1 and primerosDigitos <= 3 and
         j < runes.len and runes[j] == sep:
        var k = j
        var grupos = 0
        var valido = true

        while k < runes.len and runes[k] == sep:
          if k + 3 >= runes.len:
            valido = false
            break
          if not (esDigitoAscii(runes[k + 1]) and
                  esDigitoAscii(runes[k + 2]) and
                  esDigitoAscii(runes[k + 3])):
            valido = false
            break
          k += 4
          inc grupos

        let sigEsAlnum = k < runes.len and (runes[k].isAlpha or esDigitoAscii(runes[k]))
        if valido and grupos >= 1 and not sigEsAlnum:
          for p in i ..< k:
            if runes[p] != sep:
              result.add($runes[p])
          i = k
          continue

    result.add($runes[i])
    inc i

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
  const prefijoSigno = "normalizacion.signo."
  const claveMiles = "normalizacion.miles.separador"

  result = normalizarBasico(texto)

  # Colapsar separadores de miles (ej. 9.999 -> 9999) antes de separar signos.
  for regla in reglas:
    if regla.clave == claveMiles and regla.valor.len > 0:
      result = colapsarSeparadorMiles(result, regla.valor)

  for regla in reglas:
    if regla.clave.startsWith(prefijoSigno):
      let signo = regla.clave[prefijoSigno.len .. ^1]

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

proc crearClaveTolerante*(
  texto: string,
  reglas: openArray[tuple[clave, valor: string]]
): string =
  const prefijo = "normalizacion.tolerancia."

  result = crearClaveBusqueda(texto, reglas)

  for regla in reglas:
    if regla.clave.startsWith(prefijo):
      let origen = regla.clave[prefijo.len .. ^1]
      if origen.len > 0:
        result = result.replace(origen, regla.valor)
