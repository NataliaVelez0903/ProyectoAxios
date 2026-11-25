import std/[options, os]
import analisis_palabras
import base_datos
import datos_destino
import representacion_intermedia
import sintactico

proc tienePaso(ri: RepresentacionIntermedia, fase: string): bool =
  for paso in ri.traza:
    if paso.fase == fase:
      return true
  result = false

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
  let sistemaK = cargarSistemaNumerico(db, versionId, "kethari")

  doAssert formatearNumero(sistemaK, 6) == "ti-vo"
  doAssert formatearNumero(sistemaK, 15) == "ra-sel"
  doAssert valorNumero(sistemaK, "ti-vo").get() == 6
  doAssert valorNumero(sistemaK, "ra-sel").get() == 15

  proc revisar(texto: string): ResultadoSintaxis =
    let analisis = analizarTexto(
      texto,
      palabras,
      reglasNormalizacion,
      reglasNumericas,
      reglasMorfologicas
    )
    parseOracion(ctx, analisis)

  let casoUno = revisar("Nosotros enviamos seis mensajes.")
  doAssert casoUno.estado == ceValido, casoUno.motivo
  doAssert casoUno.ri.sujeto.concepto == "nosotros"
  doAssert casoUno.ri.objeto.concepto == "mensaje"
  doAssert casoUno.ri.cantidad.isSome and casoUno.ri.cantidad.get().valor == 6
  doAssert casoUno.ri.verbo.concepto == "enviar"
  doAssert casoUno.ri.verbo.tiempo == tgPresente
  doAssert tienePaso(casoUno.ri, "cantidad")

  let casoDos = revisar("Nosotros fuimos al hogar.")
  doAssert casoDos.estado == ceValido, casoDos.motivo
  doAssert casoDos.ri.verbo.concepto == "venir"
  doAssert casoDos.ri.verbo.tiempo == tgPreterito
  doAssert casoDos.ri.objeto.concepto == "hogar"
  doAssert tienePaso(casoDos.ri, "contexto")

  let casoTres = revisar("¿Cuándo van a llegar?")
  doAssert casoTres.estado == ceValido, casoTres.motivo
  doAssert casoTres.ri.tipo == toPreguntaCuando
  doAssert casoTres.ri.interrogativo == "pregunta_cuando"
  doAssert casoTres.ri.verbo.tiempo == tgFuturoPerifrastico
  doAssert casoTres.ri.sujeto.concepto == "ellos_ellas"
  doAssert tienePaso(casoTres.ri, "sujeto")

  let casoCuatro = revisar("Tu planeta.")
  doAssert casoCuatro.estado == ceValido, casoCuatro.motivo
  doAssert casoCuatro.ri.verbo.forma.len == 0
  doAssert casoCuatro.ri.posesion.isSome
  doAssert casoCuatro.ri.posesion.get().poseedor == "tu_usted"
  doAssert casoCuatro.ri.sujeto.concepto == "planeta"
  doAssert tienePaso(casoCuatro.ri, "oracion")

  let casoCinco = revisar("No vemos naves.")
  doAssert casoCinco.estado == ceValido, casoCinco.motivo
  doAssert casoCinco.ri.verbo.negado
  doAssert casoCinco.ri.objeto.concepto == "nave"
  doAssert casoCinco.ri.objeto.numero == ngPlural

  let casoSeis = revisar("Llegarán quince naves.")
  doAssert casoSeis.estado == ceValido, casoSeis.motivo
  doAssert casoSeis.ri.cantidad.isSome and casoSeis.ri.cantidad.get().valor == 15
  doAssert casoSeis.ri.sujeto.concepto == "nave"
  doAssert casoSeis.ri.objeto.concepto.len == 0

  let casoSiete = revisar("xyz")
  doAssert casoSiete.estado == ceError

  echo "Pruebas de sintaxis: 7 de 7"

main()
