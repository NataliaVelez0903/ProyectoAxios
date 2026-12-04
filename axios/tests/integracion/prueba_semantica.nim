import std/os
import base_datos
import representacion_intermedia
import validador_kethari
import validador_ozh
import validador_semantico


proc main() =
  let rutaBD =
    if paramCount() > 0:
      paramStr(1)
    else:
      "BD/BaseAxios_evidencial_pruebas.db"

  let db = abrirBase(rutaBD)
  defer: cerrarBase(db)

  let versionId =
    if paramCount() > 1:
      obtenerVersion(db, paramStr(2))
    else:
      obtenerVersionActual(db).id

  echo "Version evaluada: ", versionId

  let valK = cargarValidadorKethari(db, versionId)
  let valO = cargarValidadorOzh(db, versionId)

  # Representacion intermedia del predicado:
  # Yo quiero agua.
  var ri = riVacia()

  ri.verbo.concepto = "querer"
  ri.verbo.tiempo = tgPresente
  ri.verbo.negado = false

  var aprobadas = 0

  echo "=== PRUEBAS SEMANTICAS KETHARI ==="

  let pruebasK = [
    ("an dahl thal", true, "Traduccion correcta"),
    ("an dahl nuthal", false, "Negacion alterada"),
    ("an dahl thalok", false, "Tiempo alterado"),
    ("an dahl tep", false, "Verbo alterado")
  ]

  for prueba in pruebasK:
    let (texto, esperado, descripcion) = prueba
    let validacion = validarKethari(valK, texto)

    doAssert validacion.valido,
      "Fallo sintactico: " & validacion.motivo

    let motivo = validarPredicadoKethari(
      ri,
      validacion
    )

    let resultado = motivo.len == 0

    doAssert resultado == esperado,
      "Fallo semantico Kethari: " & descripcion

    echo "[OK] ", descripcion

    if motivo.len > 0:
      echo "     Rechazo: ", motivo

    inc aprobadas

  echo ""
  echo "=== PRUEBAS SEMANTICAS OZH ==="

  let pruebasO = [
    ("lom mar ʔen naʔ", true, "Traduccion correcta"),
    ("ne lom mar ʔen naʔ", false, "Negacion alterada"),
    ("ʔoka lom mar ʔen naʔ", false, "Tiempo alterado"),
    ("bo mar ʔen naʔ", false, "Verbo alterado")
  ]

  for prueba in pruebasO:
    let (texto, esperado, descripcion) = prueba
    let validacion = validarOzh(valO, texto)

    doAssert validacion.valido,
      "Fallo sintactico: " & validacion.motivo

    let motivo = validarPredicadoOzh(
      ri,
      valO,
      validacion
    )

    let resultado = motivo.len == 0

    doAssert resultado == esperado,
      "Fallo semantico Ozh: " & descripcion

    echo "[OK] ", descripcion

    if motivo.len > 0:
      echo "     Rechazo: ", motivo

    inc aprobadas

  echo ""
  echo "Pruebas semanticas: ", aprobadas, " de 8 OK"


when isMainModule:
  main()