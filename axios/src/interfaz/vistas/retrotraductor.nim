# Vista del retrotraductor: delega las operaciones en el motor CLI.
import std/strutils
import ../controlador

proc retrotraducirDesdeVista*(texto, bd: string, idioma: int,
                              traza: bool): ResultadoMotor =
  let entrada = texto.strip()
  if entrada.len == 0:
    raise newException(ValueError, "Escribe una oración en Kethari u Ozh.")
  if entrada.startsWith("--") or entrada in ["-t", "-h", "ayuda"]:
    raise newException(ValueError, "La entrada no debe ser una opción del CLI.")
  let idiomas = ["kethari", "ozh"]
  if idioma < 0 or idioma >= idiomas.len:
    raise newException(ValueError, "Selecciona el idioma de origen.")
  var argumentos = @["retrotraducir", idiomas[idioma], entrada]
  if traza: argumentos.add("--traza")
  result = ejecutarMotor(argumentos, bd)
