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
  of tgPreterito, tgImperfecto, tgProspectivoPasado:
    usarRegla(candidato, reglas, "tiempo.pasado.sufijo")
  of tgFuturo, tgFuturoPerifrastico:
    usarRegla(candidato, reglas, "tiempo.futuro.sufijo")
  else:
    usarRegla(candidato, reglas, "tiempo.presente.sufijo")

proc formaPronombreConClusividad(
  candidato: var Candidato,
  gen: GeneradorDestino,
  concepto: string,
  clusividad: Clusividad
): string =
  let opciones = formasDeConcepto(gen.formas, concepto)
  if opciones.len > 1:
    let claveClus =
      if clusividad == clExclusivo:
        "pronombre." & concepto & ".exclusivo"
      else:
        "pronombre." & concepto & ".inclusivo"
    let preferida = usarRegla(candidato, gen.reglas, claveClus)
    if preferida.len > 0:
      let exacta = formaExacta(gen.formas, concepto, preferida)
      if exacta.len > 0:
        candidato.traza.add("D016: " & claveClus & " -> " & exacta)
        return exacta

  result = primeraForma(gen.formas, concepto)

proc aplicarNumeroYPlural(
  candidato: var Candidato,
  gen: GeneradorDestino,
  baseForma: string,
  entidad: Entidad
): string =
  if baseForma.len == 0:
    return ""

  var sustantivo = baseForma

  # En Kethari el plural -esh se aplica siempre en sustantivos plurales (con o sin numero).
  let sufijoPlural = usarRegla(candidato, gen.reglas, "plural.sufijo")
  let pluralConNum = usarRegla(candidato, gen.reglas, "plural.con_numero")
  let esSustantivo = entidad.categoria != "pronombre" and entidad.categoria != "interrogativo"

  let debePluralizar =
    esSustantivo and sufijoPlural.len > 0 and (
      entidad.numero == ngPlural or
      (entidad.cantidad.isSome and entidad.cantidad.get().valor > 1 and pluralConNum == "1")
    )

  if debePluralizar:
    sustantivo = sustantivo & sufijoPlural

  # Posesion sobre la entidad (segun regla poseedor.posicion en SQLite).
  if entidad.posesion.isSome:
    let posInfo = entidad.posesion.get()
    let poseedor = formaPronombreConClusividad(
      candidato, gen, posInfo.poseedorConcepto, entidad.clusividad
    )
    if poseedor.len == 0:
      candidato.motivo = candidato.motivo & " Sin forma destino para poseedor: " & posInfo.poseedorConcepto
      return ""
    let posicionPos = usarRegla(candidato, gen.reglas, "poseedor.posicion")
    case posicionPos
    of "antes_poseido":
      sustantivo = poseedor & " " & sustantivo
    of "despues_poseido":
      sustantivo = sustantivo & " " & poseedor
    else:
      candidato.motivo = candidato.motivo &
        " Falta regla valida de poseedor.posicion en SQLite"
      return ""

  # Cantidad sobre la entidad (segun regla numero.posicion y sistema numerico en SQLite).
  if entidad.cantidad.isSome:
    let numeroTxt = formatearNumero(gen.sistema, entidad.cantidad.get().valor)
    let posicionNum = usarRegla(candidato, gen.reglas, "numero.posicion")
    case posicionNum
    of "despues_sustantivo":
      sustantivo = sustantivo & " " & numeroTxt
    of "antes_sustantivo":
      sustantivo = numeroTxt & " " & sustantivo
    else:
      candidato.motivo = candidato.motivo &
        " Falta regla valida de numero.posicion en SQLite"
      return ""

  result = sustantivo

proc realizarEntidad(
  candidato: var Candidato,
  gen: GeneradorDestino,
  entidad: Entidad
): string =
  if entidad.concepto.len == 0:
    return ""

  # Si el sujeto es el mismo interrogativo (ej. "quien"), ya se emite en la posicion interrogativa.
  if entidad.categoria == "interrogativo":
    return ""

  let baseForma =
    if entidad.categoria == "pronombre":
      formaPronombreConClusividad(candidato, gen, entidad.concepto, entidad.clusividad)
    else:
      primeraForma(gen.formas, entidad.concepto)

  if baseForma.len == 0:
    candidato.motivo = candidato.motivo & " Sin forma destino para: " & entidad.concepto
    return ""

  result = aplicarNumeroYPlural(candidato, gen, baseForma, entidad)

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

proc generarKethari*(gen: GeneradorDestino, ri: RepresentacionIntermedia): Candidato =
  result = Candidato(
    idioma: "kethari",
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

  let obligatorio = usarRegla(result, gen.reglas, "sujeto.obligatorio")
  if obligatorio == "1" and ri.sujeto.concepto.len == 0:
    motivos.add("Sujeto obligatorio ausente")

  var interrogativoTxt = ""
  if ri.interrogativo.len > 0:
    interrogativoTxt = primeraForma(gen.formas, ri.interrogativo)
    if interrogativoTxt.len == 0:
      motivos.add("Sin forma interrogativa destino para: " & ri.interrogativo)

  let sujetoTxt = realizarEntidad(result, gen, ri.sujeto)
  let objetoTxt = realizarEntidad(result, gen, ri.objeto)

  var verboTxt = primeraForma(gen.formas, ri.verbo.concepto)
  if verboTxt.len == 0:
    motivos.add("Sin forma verbal destino para: " & ri.verbo.concepto)
  else:
    if ri.verbo.negado:
      verboTxt = usarRegla(result, gen.reglas, "negacion.prefijo") & verboTxt
    verboTxt = verboTxt & sufijoTiempo(result, gen.reglas, ri.verbo.tiempo)

  var piezas: seq[string] = @[]

  let posInterrogativo = usarRegla(result, gen.reglas, "interrogativo.posicion")
  if interrogativoTxt.len > 0 and posInterrogativo != "final":
    piezas.add(interrogativoTxt)

  # Aplicar el orden de constituyentes desde SQLite (regla "orden": sujeto,objeto,verbo).
  let ordenRegla = usarRegla(result, gen.reglas, "orden")
  if ordenRegla.len == 0:
    motivos.add("Falta regla de orden gramatical Kethari en SQLite")
    finalizar(result, motivos)
    return

  let constituyentes = ordenRegla.split(',')

  for constituyente in constituyentes:
    case constituyente.strip()
    of "sujeto":
      if sujetoTxt.len > 0:
        piezas.add(sujetoTxt)
    of "objeto":
      if objetoTxt.len > 0:
        piezas.add(objetoTxt)
    of "verbo":
      if verboTxt.len > 0:
        piezas.add(verboTxt)
    else:
      discard

  if interrogativoTxt.len > 0 and posInterrogativo == "final":
    piezas.add(interrogativoTxt)

  if ri.tipo != toAfirmacion:
    let particulaFinal = usarRegla(result, gen.reglas, "pregunta.final")
    if particulaFinal.len > 0:
      piezas.add(particulaFinal)

  # Sin signos espanoles ¿...? (las senales Kethari cierran unicamente con la particula ka).
  result.texto = piezas.join(" ")
  finalizar(result, motivos)
