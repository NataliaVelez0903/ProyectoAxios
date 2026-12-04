# Vista del traductor: prepara argumentos y delega en el controlador.
import std/strutils
import ../controlador

proc traducirDesdeVista*(texto, bd: string, evidencia: int,
                         traza: bool): ResultadoMotor =
  let entrada = texto.strip()
  if entrada.len == 0:
    raise newException(ValueError, "Escribe una oracion en espanol.")
  # El CLI procesa banderas globales; no aceptar una entrada que sea una opcion.
  if entrada.startsWith("--") or entrada in ["-t", "-h", "ayuda"]:
    raise newException(ValueError, "La entrada no debe ser una opcion del CLI.")
  let opciones = ["", "directo", "reportado", "inferido"]
  if evidencia < 0 or evidencia >= opciones.len:
    raise newException(ValueError, "Selecciona la evidencia.")
  var argumentos = @["traducir", entrada]
  if evidencia > 0: argumentos.add(@["--evidencia", opciones[evidencia]])
  if traza: argumentos.add("--traza")
  result = ejecutarMotor(argumentos, bd)


# Extrae solo el resumen final, no las lineas de los generadores de la traza.
# La salida original se conserva para el diagnostico y el portapapeles.
type ResumenTraduccion* = object
  estado*, kethari*, ozh*: string

proc resumirTraduccion*(salida: string): ResumenTraduccion =
  let lineas = salida.splitLines()
  var inicio = -1
  for i, linea in lineas:
    if linea.startsWith("Pregunta #") and " | Estado: " in linea:
      inicio = i
  if inicio < 0:
    return

  result.estado = lineas[inicio].strip()
  for i in inicio + 1 ..< lineas.len:
    let linea = lineas[i]
    if linea.startsWith("Kethari:"):
      result.kethari = linea["Kethari:".len .. ^1].strip()
    elif linea.startsWith("Ozh:"):
      result.ozh = linea["Ozh:".len .. ^1].strip()
