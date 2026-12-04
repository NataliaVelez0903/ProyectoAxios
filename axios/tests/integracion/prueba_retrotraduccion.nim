import std/[os, strutils]
import base_datos
import retrotraduccion
import casos_esperados

proc comprobar(condicion: bool, descripcion: string, total: var int) =
  doAssert condicion, descripcion
  inc total
  echo "[OK] ", descripcion

proc main() =
  let ruta = if paramCount() > 0: paramStr(1) else: "BD/BaseAxios_evidencial_pruebas.db"
  let db = abrirBase(ruta)
  defer: cerrarBase(db)
  let versionId =
    if paramCount() > 1:
      obtenerVersion(db, paramStr(2))
    else:
      obtenerVersionActual(db).id
  echo "Version evaluada: ", versionId
  var reconocimiento = 0
  var especificas = 0

  echo "=== RECONOCIMIENTO INVERSO DE LOS 38 PARES ==="
  for caso in casos:
    let k = retroKethari(db, versionId, caso.kethariEsperado)
    let o = retroOzh(db, versionId, caso.ozhEsperado)
    comprobar(k.valido and k.glosas.len > 0,
      "Kethari #" & $caso.id & ": " & caso.kethariEsperado & " | " & k.motivo,
      reconocimiento)
    comprobar(o.valido and o.glosas.len > 0,
      "Ozh #" & $caso.id & ": " & caso.ozhEsperado & " | " & o.motivo,
      reconocimiento)

  echo "\n=== COMPROBACIONES DE SIGNIFICADO ==="
  let kPresente = retroKethari(db, versionId, "an dahl thal")
  let oPresente = retroOzh(db, versionId, "lom mar ʔen naʔ")
  comprobar("Yo quiero agua." in kPresente.oraciones, "Kethari: presente y conjugacion", especificas)
  comprobar("Yo quiero agua." in oPresente.oraciones, "Ozh: presente y conjugacion", especificas)

  let kNegado = retroKethari(db, versionId, "iresh parn nuthal")
  let oNegado = retroOzh(db, versionId, "ne lom tho oruvi ilu")
  comprobar("no quieren paz." in kNegado.oraciones.join(" | "), "Kethari: negacion", especificas)
  comprobar("no quieren paz." in oNegado.oraciones.join(" | "), "Ozh: negacion", especificas)

  let kNumero = retroKethari(db, versionId, "ra-sel kumesh vinok")
  let oNumero = retroOzh(db, versionId, "ʔoka sur mar ois-ulo gor")
  comprobar("ra-sel -> 15" in kNumero.glosas, "Kethari: base 6 a decimal", especificas)
  comprobar("ois-ulo -> 15" in oNumero.glosas, "Ozh: base 10 a decimal", especificas)
  comprobar("15 naves vinieron." in kNumero.oraciones or "15 naves llegaron." in kNumero.oraciones,
    "Kethari: cantidad, plural y pasado", especificas)

  for par in [("zi", "directo"), ("mar", "reportado"), ("tho", "inferido")]:
    let r = retroOzh(db, versionId, "lom " & par[0] & " ʔen naʔ")
    comprobar(r.valido and (par[0] & " -> [evidencial: " & par[1] & "]") in r.glosas,
      "Ozh: evidencial " & par[1], especificas)

  let kIncl = retroKethari(db, versionId, "anul parn thal")
  let kExcl = retroKethari(db, versionId, "anir ombraesh salok")
  comprobar("[inclusivo]" in kIncl.glosas.join(" | "), "Kethari: clusividad inclusiva", especificas)
  comprobar("[exclusivo]" in kExcl.glosas.join(" | "), "Kethari: clusividad exclusiva", especificas)

  let kPose = retroKethari(db, versionId, "an hosk")
  let oPose = retroOzh(db, versionId, "beth ʔen")
  comprobar("[poseedor: " in kPose.lecturas.join(" | "), "Kethari: posesion estructurada", especificas)
  comprobar("[poseedor: " in oPose.lecturas.join(" | "), "Ozh: posesion estructurada", especificas)

  let kInvalido = retroKethari(db, versionId, "xyz abc")
  let oInvalido = retroOzh(db, versionId, "xyz abc")
  comprobar(not kInvalido.valido and kInvalido.motivo.len > 0, "Kethari: rechazo de entrada invalida", especificas)
  comprobar(not oInvalido.valido and oInvalido.motivo.len > 0, "Ozh: rechazo de entrada invalida", especificas)

  echo "\nReconocimiento inverso: ", reconocimiento, " de 76 OK"
  echo "Comprobaciones especificas: ", especificas, " de 16 OK"
  echo "Total: ", reconocimiento + especificas, " de 92 OK"

when isMainModule:
  main()
