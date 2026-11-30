import std/[options, os]
import base_datos
import registro_correcciones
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

  let versionId = obtenerVersion(db, "motor-1")
  let rNorm = cargarReglasNormalizacion(db, versionId)
  let rNum = cargarReglasNumericas(db, versionId)
  let rMorf = cargarReglasMorfologicas(db, versionId)
  let rSint = cargarReglasSintaxis(db, versionId)
  let palabras = cargarVocabularioEspanol(db, versionId)
  let verbos = cargarVerbosEspanol(db, versionId)
  let sustantivos = cargarSustantivosEspanol(db, versionId)
  let ctx = cargarContexto(db, versionId)
  let sistemaK = cargarSistemaNumerico(db, versionId, "kethari")

  # Conversion numerica base 6 ida y vuelta + manejo seguro de invalido
  doAssert formatearNumero(sistemaK, 6) == "ti-vo"
  doAssert formatearNumero(sistemaK, 15) == "ra-sel"
  doAssert formatearNumero(sistemaK, 26) == "mok-ra"
  doAssert valorNumero(sistemaK, "ti-vo") == some(6)
  doAssert valorNumero(sistemaK, "ra-sel") == some(15)
  doAssert valorNumero(sistemaK, "mok-ra") == some(26)
  doAssert valorNumero(sistemaK, "").isNone
  doAssert valorNumero(sistemaK, "invalido").isNone

  proc revisar(texto: string): ResultadoSintaxis =
    let flujo = analizarYCorregir(
      texto, palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
    )
    parseOracion(ctx, flujo.final)

  let casoUno = revisar("Ayer enviamos seis mensajes.")
  doAssert casoUno.estado == ceValido, casoUno.motivo
  doAssert casoUno.ri.sujeto.concepto == "nosotros"
  doAssert casoUno.ri.sujeto.clusividad == clExclusivo
  doAssert casoUno.ri.objeto.concepto == "mensaje"
  doAssert casoUno.ri.objeto.cantidad.isSome and casoUno.ri.objeto.cantidad.get().valor == 6
  doAssert casoUno.ri.verbo.concepto == "enviar"
  doAssert casoUno.ri.verbo.tiempo == tgPreterito
  doAssert tienePaso(casoUno.ri, "cantidad")

  # El verbo "ir" no se inventa -> retenido
  let casoDos = revisar("Nosotros fuimos al hogar.")
  doAssert casoDos.estado == ceRetendido
  doAssert casoDos.ri.motivosRetencion.len > 0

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
  doAssert casoCuatro.ri.sujeto.posesion.isSome
  doAssert casoCuatro.ri.sujeto.posesion.get().poseedorConcepto == "tu_usted"
  doAssert casoCuatro.ri.sujeto.concepto == "planeta"
  doAssert tienePaso(casoCuatro.ri, "oracion")

  let casoCinco = revisar("No vemos naves.")
  doAssert casoCinco.estado == ceValido, casoCinco.motivo
  doAssert casoCinco.ri.verbo.negado
  doAssert casoCinco.ri.objeto.concepto == "nave"
  doAssert casoCinco.ri.objeto.numero == ngPlural

  let casoSeis = revisar("Quince naves envían mensajes.")
  doAssert casoSeis.estado == ceValido, casoSeis.motivo
  doAssert casoSeis.ri.sujeto.cantidad.isSome and casoSeis.ri.sujeto.cantidad.get().valor == 15
  doAssert casoSeis.ri.sujeto.concepto == "nave"
  doAssert casoSeis.ri.objeto.concepto == "mensaje"
  doAssert casoSeis.ri.objeto.cantidad.isNone

  let casoSiete = revisar("¿Quién envió el mensaje?")
  doAssert casoSiete.estado == ceValido, casoSiete.motivo
  doAssert casoSiete.ri.tipo == toPreguntaQuien
  doAssert casoSiete.ri.sujeto.concepto == "pregunta_quien"
  doAssert casoSiete.ri.objeto.concepto == "mensaje"

  let casoOcho = revisar("xyz")
  doAssert casoOcho.estado == ceRetendido

  echo "Pruebas de sintaxis: 8 de 8 OK"

main()
