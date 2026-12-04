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
  of tgPreterito, tgImperfecto, tgProspectivoPasado:
    usarRegla(candidato, reglas, "tiempo.pasado.marcador")
  of tgFuturo, tgFuturoPerifrastico:
    usarRegla(candidato, reglas, "tiempo.futuro.marcador")
  else:
    usarRegla(candidato, reglas, "tiempo.presente.marcador")

proc realizarEntidad(
  candidato: var Candidato,
  gen: GeneradorDestino,
  entidad: Entidad
): string =
  if entidad.concepto.len == 0:
    return ""

  # Si el sujeto es el mismo interrogativo (ej. "quien"), se emite en la posicion interrogativa.
  if entidad.categoria == "interrogativo":
    return ""

  var resultado = primeraForma(gen.formas, entidad.concepto)
  if resultado.len == 0:
    candidato.motivo = candidato.motivo & " Sin forma destino para: " & entidad.concepto
    return ""

  # Ozh no marca plurales en sustantivos (regla plural.sufijo = "" en SQLite).
  let sufijoPlural = usarRegla(candidato, gen.reglas, "plural.sufijo")
  if sufijoPlural.len > 0 and entidad.numero == ngPlural and entidad.categoria != "pronombre":
    resultado = resultado & sufijoPlural

  # Posesion segun regla poseedor.posicion en SQLite (despues_poseido: thum sha).
  if entidad.posesion.isSome:
    let posInfo = entidad.posesion.get()
    let poseedor = primeraForma(gen.formas, posInfo.poseedorConcepto)
    if poseedor.len == 0:
      candidato.motivo = candidato.motivo & " Sin forma destino para poseedor: " & posInfo.poseedorConcepto
      return ""
    let posicionPos = usarRegla(candidato, gen.reglas, "poseedor.posicion")
    if posicionPos == "antes_poseido":
      resultado = poseedor & " " & resultado
    else:
      resultado = resultado & " " & poseedor

  # Cantidad segun regla numero.posicion y sistema numerico base 10 en SQLite.
  if entidad.cantidad.isSome:
    let numeroTxt = formatearNumero(gen.sistema, entidad.cantidad.get().valor)
    let posicionNum = usarRegla(candidato, gen.reglas, "numero.posicion")
    if posicionNum == "despues_sustantivo":
      resultado = resultado & " " & numeroTxt
    else:
      resultado = numeroTxt & " " & resultado

  result = resultado

proc evidencialDeRI(
  candidato: var Candidato,
  gen: GeneradorDestino,
  ri: RepresentacionIntermedia
): string =
  let obligatorio = usarRegla(
    candidato,
    gen.reglas,
    "evidencial.obligatorio"
  )

  case ri.evidencia
  of evObservacionDirecta:
    result = usarRegla(
      candidato,
      gen.reglas,
      "evidencial.directo"
    )

  of evInferido:
    result = usarRegla(
      candidato,
      gen.reglas,
      "evidencial.inferido"
    )

  of evReportado:
    result = usarRegla(
      candidato,
      gen.reglas,
      "evidencial.reportado"
    )

  of evNoEspecificada:
    let claveDefecto = usarRegla(
      candidato,
      gen.reglas,
      "evidencial.defecto"
    )

    if claveDefecto notin [
      "evidencial.directo",
      "evidencial.inferido",
      "evidencial.reportado"
    ]:
      candidato.motivo = candidato.motivo &
        " Falta politica valida de evidencialidad en SQLite"
      return ""

    result = usarRegla(
      candidato,
      gen.reglas,
      claveDefecto
    )

    candidato.traza.add(
      "D017: evidencial " & result &
      " por defecto segun SQLite"
    )

    if obligatorio == "1":
      candidato.traza.add(
        "D017: entrada sin fuente evidencial explicita"
      )

proc finalizar(candidato: var Candidato, motivos: var seq[string]) =
  if candidato.motivo.len > 0:
    motivos.add(candidato.motivo.strip())
  if motivos.len > 0:
    candidato.estado = ceRetendido
    candidato.texto = ""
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

  # Nunca generar traduccion si la RI viene retenida (condicion de no invencion).
  if ri.motivosRetencion.len > 0:
    result.estado = ceRetendido
    result.motivo = ri.motivosRetencion.join("; ")
    return

  var motivos: seq[string] = @[]
  let esNominal = ri.verbo.concepto.len == 0 and ri.verbo.forma.len == 0 and ri.sujeto.concepto.len > 0

  if esNominal:
    let nominal = realizarEntidad(result, gen, ri.sujeto)
    if nominal.len > 0:
      result.texto = nominal
    else:
      motivos.add("Faltan formas destino para la frase nominal")
    finalizar(result, motivos)
    return

  let obligatorioSujeto = usarRegla(result, gen.reglas, "sujeto.obligatorio")
  if obligatorioSujeto == "1" and ri.sujeto.concepto.len == 0:
    motivos.add("Sujeto obligatorio ausente")

  let marcador = marcadorTiempo(result, gen.reglas, ri.verbo.tiempo)
  let posTiempo = usarRegla(result, gen.reglas, "tiempo.marcador.posicion")

  var verboTxt = primeraForma(gen.formas, ri.verbo.concepto)
  var negacionTxt = ""
  let posNegacion = usarRegla(result, gen.reglas, "negacion.posicion")
  var evidencialTxt = ""

  if verboTxt.len == 0:
    motivos.add("Sin forma verbal destino para: " & ri.verbo.concepto)
  else:
    if ri.verbo.negado:
      negacionTxt = usarRegla(result, gen.reglas, "negacion.palabra")
    if ri.tipo != toAfirmacion:
      verboTxt = usarRegla(result, gen.reglas, "pregunta.prefijo") & verboTxt
    evidencialTxt = evidencialDeRI(result, gen, ri)
    if evidencialTxt.len == 0 and usarRegla(result, gen.reglas, "evidencial.obligatorio") == "1":
      motivos.add("Particula evidencial obligatoria ausente en reglas")

  let sujetoTxt = realizarEntidad(result, gen, ri.sujeto)
  let objetoTxt = realizarEntidad(result, gen, ri.objeto)

  var interrogativoTxt = ""
  if ri.interrogativo.len > 0:
    interrogativoTxt = primeraForma(gen.formas, ri.interrogativo)
    if interrogativoTxt.len == 0:
      motivos.add("Sin forma interrogativa destino para: " & ri.interrogativo)

  var piezas: seq[string] = @[]

  if marcador.len > 0 and posTiempo != "final":
    piezas.add(marcador)

  let posInterrogativo = usarRegla(result, gen.reglas, "interrogativo.posicion")
  if interrogativoTxt.len > 0 and posInterrogativo == "inicio":
    piezas.add(interrogativoTxt)

  # Aplicar el orden de constituyentes desde SQLite (regla "orden": verbo,evidencial,sujeto,objeto).
  let ordenRegla = usarRegla(result, gen.reglas, "orden")
  if ordenRegla.len == 0:
    motivos.add("Falta regla de orden gramatical Ozh en SQLite")
    finalizar(result, motivos)
    return

  let constituyentes = ordenRegla.split(',')

  for constituyente in constituyentes:
    case constituyente.strip()
    of "verbo":
      if negacionTxt.len > 0 and posNegacion != "despues_verbo":
        piezas.add(negacionTxt)
      if verboTxt.len > 0:
        piezas.add(verboTxt)
      if negacionTxt.len > 0 and posNegacion == "despues_verbo":
        piezas.add(negacionTxt)
    of "evidencial":
      if evidencialTxt.len > 0:
        piezas.add(evidencialTxt)
    of "sujeto":
      if sujetoTxt.len > 0:
        piezas.add(sujetoTxt)
    of "objeto":
      if objetoTxt.len > 0:
        piezas.add(objetoTxt)
    else:
      discard

  if interrogativoTxt.len > 0 and posInterrogativo != "inicio":
    piezas.add(interrogativoTxt)

  if marcador.len > 0 and posTiempo == "final":
    piezas.add(marcador)

  result.texto = piezas.join(" ")
  finalizar(result, motivos)
