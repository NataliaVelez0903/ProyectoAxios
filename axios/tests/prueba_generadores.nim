import std/os
import casos_esperados

proc main() =
  let ruta = if paramCount() > 0: paramStr(1) else: "BD/BaseAxios_verificada.db"
  let aprobados = ejecutarCasosEsperados(ruta)
  echo "Pruebas de generadores y validadores: ", aprobados, " de ", casos.len, " OK"

main()
