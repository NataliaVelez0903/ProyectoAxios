import std/[os, strutils]
import analisis_palabras
import base_datos
import casos_esperados
import datos_destino
import generador_kethari
import generador_ozh
import representacion_intermedia
import sintactico

proc main() =
  let ruta = if paramCount() > 0: paramStr(1) else: "BD/BaseAxios_verificada.db"
  let db = abrirBase(ruta)
  defer: cerrarBase(db)

  let versionId = obtenerVersion(db, "morfologia-3")
  let reglasNormalizacion = cargarReglasNormalizacion(db, versionId)
  let reglasNumericas = cargarReglasNumericas(db, versionId)
  let reglasMorfologicas = cargarReglasMorfologicas(db, versionId)
  let palabras = cargarVocabularioEspanol(db, versionId)
  let ctx = Contexto(formasEs: cargarFormasLexicas(db, versionId, "es"))
  let generadorK = cargarGenerador(db, versionId, "kethari")
  let generadorO = cargarGenerador(db, versionId, "ozh")

  var aprobados = 0

  for caso in casos:
    let analisis = analizarTexto(
      caso.entrada,
      palabras,
      reglasNormalizacion,
      reglasNumericas,
      reglasMorfologicas
    )

    let sintaxis = parseOracion(ctx, analisis)
    doAssert sintaxis.estado == ceValido,
      "Caso " & $caso.id & ": sintaxis " & $sintaxis.estado & " " & sintaxis.motivo

    var ri = sintaxis.ri
    ri.evidencial = caso.evidencial

    let candidato =
      if caso.idioma == "kethari":
        generarKethari(generadorK, ri)
      else:
        generarOzh(generadorO, ri)

    doAssert candidato.estado == ceValido,
      "Caso " & $caso.id & ": candidato " & $candidato.estado & " " & candidato.motivo

    doAssert candidato.texto == caso.esperado,
      "Caso " & $caso.id & ": esperado '" & caso.esperado & "', obtenido '" & candidato.texto & "'"

    if caso.id == 9:
      doAssert "D017" in candidato.traza.join(" "), "Falta la traza del evidencial por defecto"
    if caso.id == 4:
      doAssert "D016" in candidato.traza.join(" "), "Falta la traza de anir/anul"

    aprobados += 1

  echo "Pruebas de generadores: ", aprobados, " de ", casos.len

main()
