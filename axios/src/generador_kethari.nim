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

proc sufijoTiempo(candidato: var Candidato, reglas: openArray[ReglaDestino], tiempo: TiempoGr): string =
  case tiempo
  of tgPreterito, tgProspectivoPasado:
    usarRegla(candidato, reglas, "tiempo.pasado.sufijo")
  of tgFuturo, tgFuturoPerifrastico:
    usarRegla(candidato, reglas, "tiempo.futuro.sufijo")
  else:
    usarRegla(candidato, reglas, "tiempo.presente.sufijo")

proc aplicarNumero(candidato: var Candidato, gen: GeneradorDestino, texto: string, cantidad: Option[CantidadRI]): string =
  if cantidad.isNone or texto.len == 0:
    return texto

  var resultado = texto
  if usarRegla(candidato, gen.reglas, "numero.posicion") == "antes_sustantivo":
    resultado = formatearNumero(gen.sistema, cantidad.get().valor) & " " & resultado

  let sufijo = usarRegla(candidato, gen.reglas, "plural.sufijo")
  if usarRegla(candidato, gen.reglas, "plural.con_numero") == "1" and cantidad.get().valor > 1 and sufijo.len > 0:
    resultado = resultado & sufijo

  result = resultado

proc formaPoseedor(candidato: var Candidato, gen: GeneradorDestino, concepto: string, tiempo: TiempoGr): string =
  if concepto == "nosotros":
    let preferida = if tiempo in [tgPreterito, tgProspectivoPasado]: "anir" else: "anul"
    let exacta = formaExacta(gen.formas, "nosotros", preferida)
    candidato.traza.add("D016: " & preferida & " segun tiempo verbal")
    if exacta.len > 0:
      return exacta

  result = primeraForma(gen.formas, concepto)

proc formaSujeto(candidato: var Candidato, gen: GeneradorDestino, ri: RepresentacionIntermedia): string =
  if ri.sujeto.concepto.len == 0:
    return ""

  result = formaPoseedor(candidato, gen, ri.sujeto.concepto, ri.verbo.tiempo)

proc formaEntidad(candidato: var Candidato, gen: GeneradorDestino, ri: RepresentacionIntermedia, entidad: Entidad, aplicarCantidad, esPoseido: bool): string =
  if entidad.concepto.len == 0:
    return ""

  var resultado = primeraForma(gen.formas, entidad.concepto)
  if resultado.len == 0:
    candidato.motivo = candidato.motivo & " Sin forma destino para: " & entidad.concepto
    return ""

  if esPoseido and ri.posesion.isSome:
    let posicion = usarRegla(candidato, gen.reglas, "poseedor.posicion")
    let poseedor = formaPoseedor(candidato, gen, ri.posesion.get().poseedor, ri.verbo.tiempo)
    if posicion == "antes_poseido" and poseedor.len > 0:
      resultado = poseedor & " " & resultado

  if aplicarCantidad:
    resultado = aplicarNumero(candidato, gen, resultado, ri.cantidad)
  elif entidad.numero == ngPlural:
    let sufijo = usarRegla(candidato, gen.reglas, "plural.sufijo")
    if sufijo.len > 0:
      resultado = resultado & sufijo

  result = resultado

proc finalizar(candidato: var Candidato, motivos: var seq[string]) =
  if candidato.motivo.len > 0:
    motivos.add(candidato.motivo.strip())
  if motivos.len > 0:
    candidato.estado = ceRetendido
    candidato.motivo = motivos.join("; ")
  else:
    candidato.estado = ceValido
    candidato.motivo = ""

proc generarKethari*(gen: GeneradorDestino, ri: RepresentacionIntermedia): Candidato =
  result = Candidato(
    idioma: "kethari",
    texto: "",
    estado: ceValido,
    motivo: "",
    reglasUsadas: @[],
    traza: @[]
  )

  var motivos: seq[string] = @[]
  let esNominal = ri.verbo.concepto.len == 0 and ri.posesion.isSome

  let obligatorio = usarRegla(result, gen.reglas, "sujeto.obligatorio")
  if obligatorio == "1" and ri.sujeto.concepto.len == 0 and not esNominal:
    motivos.add("sujeto obligatorio ausente")

  if esNominal:
    let poseedor = formaPoseedor(result, gen, ri.posesion.get().poseedor, ri.verbo.tiempo)
    let poseidoConcepto = if ri.objeto.concepto.len > 0: ri.objeto.concepto else: ri.sujeto.concepto
    let poseido = primeraForma(gen.formas, poseidoConcepto)
    discard usarRegla(result, gen.reglas, "poseedor.posicion")
    if poseedor.len > 0 and poseido.len > 0:
      result.texto = poseedor & " " & poseido
    else:
      motivos.add("Faltan formas para la frase posesiva")
    finalizar(result, motivos)
    return

  var piezas: seq[string] = @[]

  if ri.interrogativo.len > 0:
    let interrogativo = primeraForma(gen.formas, ri.interrogativo)
    if interrogativo.len > 0:
      piezas.add(interrogativo)
      discard usarRegla(result, gen.reglas, "interrogativo.posicion")

  var sujeto = formaSujeto(result, gen, ri)
  let cantidadEnSujeto = ri.objeto.concepto.len == 0
  if cantidadEnSujeto:
    sujeto = aplicarNumero(result, gen, sujeto, ri.cantidad)
  if sujeto.len > 0:
    piezas.add(sujeto)

  let objeto = formaEntidad(result, gen, ri, ri.objeto, not cantidadEnSujeto, ri.posesion.isSome)
  if objeto.len > 0:
    piezas.add(objeto)

  var verbo = primeraForma(gen.formas, ri.verbo.concepto)
  if verbo.len == 0:
    motivos.add("Sin forma verbal destino para: " & ri.verbo.concepto)
  else:
    if ri.verbo.negado:
      verbo = usarRegla(result, gen.reglas, "negacion.prefijo") & verbo
    verbo = verbo & sufijoTiempo(result, gen.reglas, ri.verbo.tiempo)
    piezas.add(verbo)

  if ri.tipo != toAfirmacion:
    let final = usarRegla(result, gen.reglas, "pregunta.final")
    if final.len > 0:
      piezas.add(final)

  result.texto = piezas.join(" ")
  if ri.tipo != toAfirmacion and result.texto.len > 0:
    result.texto = "¿" & result.texto & "?"

  finalizar(result, motivos)
