# Vista de diccionario: consulta de vocabulario versionado mediante la CLI.
import std/[strutils, times]
import ../controlador

proc diccionarioDesdeVista*(bd, termino, fechaConsulta: string): ResultadoMotor =
  let palabra = termino.strip()
  if palabra.len == 0:
    raise newException(ValueError, "Escribe una palabra para consultar.")
  if palabra.startsWith("-") or palabra.toLowerAscii() == "ayuda":
    raise newException(ValueError, "Introduce un término, no una opción de la CLI.")
  let fecha = fechaConsulta.strip()
  var argumentos = @["palabra", palabra]
  if fecha.len > 0:
    if fecha.len != 10 or fecha[4] != '-' or fecha[7] != '-':
      raise newException(ValueError, "Usa una fecha con formato AAAA-MM-DD.")
    for i, c in fecha:
      if i != 4 and i != 7 and c notin {'0'..'9'}:
        raise newException(ValueError, "Usa una fecha con formato AAAA-MM-DD.")
    try:
      discard parse(fecha, "yyyy-MM-dd")
    except ValueError:
      raise newException(ValueError, "La fecha no es válida. Usa AAAA-MM-DD.")
    argumentos.add(@["--fecha", fecha])
  result = ejecutarMotor(argumentos, bd)
