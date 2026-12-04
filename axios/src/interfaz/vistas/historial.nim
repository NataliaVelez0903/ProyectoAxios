# Vista de historial: consulta los registros a traves del motor CLI.
import std/[strutils, times]
import ../controlador

proc historialDesdeVista*(bd, desde: string): ResultadoMotor =
  let fecha = desde.strip()
  var argumentos = @["historial"]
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
    argumentos.add(@["desde", fecha])
  result = ejecutarMotor(argumentos, bd)
