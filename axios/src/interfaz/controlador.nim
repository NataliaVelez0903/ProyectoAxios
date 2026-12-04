# Conexion con el motor CLI, sin shell ni duplicacion de reglas.
import std/[os, osproc, streams, strutils]

type ResultadoMotor* = object
  salida*: string
  codigo*: int

proc raizProyecto*(): string = parentDir(getAppDir())

proc basePredeterminada*(): string =
  result = "BD/datos/BaseAxios_verificada.db"

proc ejecutarMotor*(argumentos: seq[string], rutaBD: string): ResultadoMotor =
  let raiz = raizProyecto()
  let motor = raiz / "build" / "axios.exe"
  if not fileExists(motor):
    raise newException(IOError, "No se encuentra build/axios.exe. Compila primero el motor.")
  let ruta = rutaBD.strip()
  if ruta.len == 0:
    raise newException(ValueError, "Indica una base SQLite.")
  let bd = if isAbsolute(ruta): ruta else: raiz / ruta
  if not fileExists(bd):
    raise newException(IOError, "No existe la base: " & bd)
  let proceso = startProcess(motor, workingDir = raiz,
    args = argumentos & @["--bd", bd],
    options = {poStdErrToStdOut, poDaemon})
  try:
    # Una lectura corta de una tuberia no implica fin de salida.
    let salida = proceso.outputStream
    var bloque = newString(4096)
    while true:
      let cantidad = salida.readData(addr bloque[0], bloque.len)
      if cantidad == 0:
        break
      result.salida.add(bloque[0 ..< cantidad])
    result.codigo = proceso.waitForExit()
  finally:
    proceso.close()
