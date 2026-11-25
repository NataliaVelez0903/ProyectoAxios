import std/[options, strutils]
import datos_destino
import representacion_intermedia

proc usarRegla(candidato: var Candidato, reglas: openArray[ReglaDestino], clave: string): string =
  result = buscarRegla(reglas, clave)
  if result.len > 0 and clave notin candidato.reglasUsadas:
    candidato.reglasUsadas.add(clave)

proc primeraForma(formas: openArray[FormaLexica], concepto: string): string =
  let opciones = formasDeConcepto(formas, concepto)
  if opciones.len > 0:
    opciones[0]
  else:
    ""

proc marcadorTiempo(candidato: var Candidato, reglas: openArray[ReglaDestino], tiempo: TiempoGr): string =
  case tiempo
  of tgPreterito, tgProspectivoPasado:
    usarRegla(candidato, reglas, "tiempo.pasado.marcador")
  of tgFuturo, tgFuturoPerifrastico:
    usarRegla(candidato, reglas, "tiempo.futuro.marcador")
  else:
    usarRegla(candidato, reglas, "tiempo.presente.marcador")

proc aplicarNumero(candidato: var Candidato, gen: GeneradorDestino, texto: string, cantidad: Option[CantidadRI]): string =
  if cantidad.isNone or texto.len == 0:
    return texto

  var resultado = texto
  let posicion = usarRegla(candidato, gen.reglas, "numero.posicion")
  if posicion.len == 0 or posicion == "antes_sustantivo":
    resultado = formatearNumero(gen.sistema, cantidad.get().valor) & " " & resultado

  result = resultado

proc formaEntidad(candidato: var Candidato, gen: GeneradorDestino, ri: RepresentacionIntermedia, entidad: Entidad, aplicarCantidad, esPoseido: bool): string =
  if entidad.concepto.len == 0:
    return ""

  var resultado = primeraForma(gen.formas, entidad.concepto)
  if resultado.len == 0:
    candidato.motivo = candidato.motivo & " Sin forma destino para: " & entidad.concepto
    return ""

  if esPoseido and ri.posesion.isSome:
    let posicion = usarRegla(candidato, gen.reglas, "poseedor.posicion")
    let poseedor = primeraForma(gen.formas, ri.posesion.get().poseedor)
    if posicion == "despues_poseido" and poseedor.len > 0:
      resultado = resultado & " " & poseedor

  if aplicarCantidad:
    resultado = aplicarNumero(candidato, gen, resultado, ri.cantidad)

  result = resultado

proc evidencialDeRI(candidato: var Candidato, gen: GeneradorDestino, ri: RepresentacionIntermedia): string =
  let obligatorio = usarRegla(candidato, gen.reglas, "evidencial.obligatorio")
  let candidatos = [
    usarRegla(candidato, gen.reglas, "evidencial.directo"),
    usarRegla(candidato, gen.reglas, "evidencial.inferido"),
    usarRegla(candidato, gen.reglas, "evidencial.reportado")
  ]

  if ri.evidencial in candidatos:
    return ri.evidencial

  let reportado = usarRegla(candidato, gen.reglas, "evidencial.reportado")
  candidato.traza.add("D017: evidencial " & reportado & " por defecto")
  if obligatorio == "1":
    candidato.traza.add("D017: senal sin valor observado")
  result = reportado

proc finalizar(candidato: var Candidato, motivos: var seq[string]) =
  if candidato.motivo.len > 0:
    motivos.add(candidato.motivo.strip())
  if motivos.len > 0:
    candidato.estado = ceRetendido
    candidato.motivo = motivos.join("; ")
  else:
    candidato.estado = ceValido
    candidato.motivo = ""

proc generarOzh*(gen: GeneradorDestino, ri: RepresentacionIntermedia): Candidato =
  result = Candidato(
    idioma: "ozh",
    texto: "",
    estado: ceValido,
    motivo: "",
    reglasUsadas: @[],
    traza: @[]
  )

  var motivos: seq[string] = @[]
  let esNominal = ri.verbo.concepto.len == 0 and ri.posesion.isSome

  let obligatorioSujeto = usarRegla(result, gen.reglas, "sujeto.obligatorio")
  if obligatorioSujeto == "1" and ri.sujeto.concepto.len == 0 and not esNominal:
    motivos.add("sujeto obligatorio ausente")

  if esNominal:
    let poseedor = primeraForma(gen.formas, ri.posesion.get().poseedor)
    let poseidoConcepto = if ri.objeto.concepto.len > 0: ri.objeto.concepto else: ri.sujeto.concepto
    let poseido = primeraForma(gen.formas, poseidoConcepto)
    discard usarRegla(result, gen.reglas, "poseedor.posicion")
    if poseedor.len > 0 and poseido.len > 0:
      result.texto = poseido & " " & poseedor
    else:
      motivos.add("Faltan formas para la frase posesiva")
    finalizar(result, motivos)
    return

  var piezas: seq[string] = @[]

  let marcador = marcadorTiempo(result, gen.reglas, ri.verbo.tiempo)
  if marcador.len > 0:
    piezas.add(marcador)

  var verbo = primeraForma(gen.formas, ri.verbo.concepto)
  if verbo.len == 0:
    motivos.add("Sin forma verbal destino para: " & ri.verbo.concepto)
  else:
    if ri.verbo.negado:
      let negacion = usarRegla(result, gen.reglas, "negacion.palabra")
      discard usarRegla(result, gen.reglas, "negacion.posicion")
      piezas.add(negacion)
    if ri.tipo != toAfirmacion:
      verbo = usarRegla(result, gen.reglas, "pregunta.prefijo") & verbo
    piezas.add(verbo)
    piezas.add(evidencialDeRI(result, gen, ri))

  let sujeto = primeraForma(gen.formas, ri.sujeto.concepto)
  let cantidadEnSujeto = ri.objeto.concepto.len == 0
  var sujetoFinal = sujeto
  if cantidadEnSujeto:
    sujetoFinal = aplicarNumero(result, gen, sujeto, ri.cantidad)
  if sujetoFinal.len > 0:
    piezas.add(sujetoFinal)

  let objeto = formaEntidad(result, gen, ri, ri.objeto, not cantidadEnSujeto, ri.posesion.isSome)
  if objeto.len > 0:
    piezas.add(objeto)

  if ri.interrogativo.len > 0:
    let interrogativo = primeraForma(gen.formas, ri.interrogativo)
    discard usarRegla(result, gen.reglas, "interrogativo.posicion")
    if interrogativo.len > 0:
      piezas.add(interrogativo)

  result.texto = piezas.join(" ")

  finalizar(result, motivos)
