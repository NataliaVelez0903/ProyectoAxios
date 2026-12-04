# Vista de carga de conocimiento: prepara argumentos para la CLI existente.
import std/[os, strutils, times]
import ../controlador

proc argumentosCarga*(rutaArchivo, fechaConsulta: string): seq[string] =
  var archivo = rutaArchivo.strip()
  # PowerShell y el explorador pueden copiar la ruta entre comillas.
  if archivo.len >= 2 and archivo[0] == '"' and archivo[^1] == '"':
    archivo = archivo[1 .. ^2]
  if archivo.len == 0:
    raise newException(ValueError, "Indica la ruta del archivo de conocimiento.")
  let ruta = if isAbsolute(archivo): archivo else: raizProyecto() / archivo
  if not fileExists(ruta):
    raise newException(IOError, "No existe el archivo: " & ruta)
  result = @["cargar", ruta]
  let fecha = fechaConsulta.strip()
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
    result.add(@["--fecha", fecha])
