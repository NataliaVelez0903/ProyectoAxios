import std/[options, strutils]
import analisis_palabras
import datos_destino
import morfologia
import numeros_en_texto
import perifrasis
import representacion_intermedia

type
  Contexto* = object
    formasEs*: seq[FormaLexica]

  ResultadoSintaxis* = object
    estado*: EstadoCandidato
    motivo*: string
    ri*: RepresentacionIntermedia

proc personaGr(valor: int): PersonaGr =
  case valor
  of 1: pgUno
  of 2: pgDos
  of 3: pgTres
  else: pgNinguna

proc numeroGr(valor: string): NumeroGr =
  case valor
  of "singular": ngSingular
  of "plural": ngPlural
  of "no_aplica": ngNoAplica
  else: ngNoAplica

proc tiempoGr(valor: string): TiempoGr =
  case valor
  of "infinitivo": tgInfinitivo
  of "presente": tgPresente
  of "preterito", "pretérito": tgPreterito
  of "imperfecto": tgImperfecto
  of "futuro": tgFuturo
  of "futuro_perifrastico": tgFuturoPerifrastico
  of "prospectivo_pasado": tgProspectivoPasado
  else: tgDesconocido

proc esParticula(lexema: string): bool =
  const particulas = [
    "¿", "?", ".", ",", ";", "!",
    "a", "al", "el", "la", "los", "las", "un", "una", "unos", "unas",
    "ningun", "ninguno", "ninguna", "ningún",
    "no", "ayer", "siempre", "ya", "tambien", "también"
  ]
  lexema in particulas

proc esPosesivo(lexema: string): bool =
  lexema in ["su", "sus", "nuestro", "nuestra", "nuestros", "nuestras", "mi", "mis", "tu", "tus"]

proc conceptoPoseedor(lexema: string): string =
  if lexema in ["mi", "mis", "nuestro", "nuestra", "nuestros", "nuestras"]:
    "nosotros"
  elif lexema in ["tu", "tus"]:
    "tu_usted"
  else:
    ""

proc conceptoLexico(ctx: Contexto, lexema: string): string =
  let directo = conceptoDeForma(ctx.formasEs, lexema)
  if directo.len > 0:
    return directo

  if lexema.endsWith("s") and lexema.len > 1:
    return conceptoDeForma(ctx.formasEs, lexema[0 .. ^2])

  result = ""

proc formaPlural(ctx: Contexto, lexema: string): bool =
  conceptoDeForma(ctx.formasEs, lexema).len == 0 and
  conceptoLexico(ctx, lexema).len > 0 and
  lexema.endsWith("s")

proc analisisEn(analisis: ResultadoAnalisis, indice: int): AnalisisPalabra =
  for entrada in analisis.palabras:
    if entrada.indiceToken == indice:
      return entrada

proc numeroEn(analisis: ResultadoAnalisis, indice: int): NumeroEnTexto =
  for numero in analisis.numeros:
    if indice >= numero.desdeToken and indice < numero.hastaToken:
      return numero

proc perifrasisEn(analisis: ResultadoAnalisis, indice: int): InterpretacionPerifrasis =
  for perifrasis in analisis.perifrasis:
    if indice >= perifrasis.desdeToken and indice < perifrasis.hastaToken:
      return perifrasis

proc conceptoDeInfinitivo(ctx: Contexto, infinitivo: string): string =
  let directo = conceptoDeForma(ctx.formasEs, infinitivo)
  if directo.len > 0:
    return directo

  if infinitivo in ["ir", "llegar", "venir"]:
    return "venir"

  if infinitivo in ["ser", "estar"]:
    return "ser_estar"

  result = ""

proc entidadDesdeConcepto(ctx: Contexto, concepto, forma: string, persona: PersonaGr, numero: NumeroGr): Entidad =
  result = entidadVacia()
  result.forma = forma
  result.concepto = concepto
  result.persona = persona
  result.numero = numero
  result.categoria = if concepto.startsWith("pregunta_"): "interrogativo" else: "sustantivo"
  if concepto.len > 0:
    result.alternativas = formasDeConcepto(ctx.formasEs, concepto)

proc verboDesdeInterpretacion(ctx: Contexto, interpretacion: InterpretacionVerbal): VerboRI =
  result = verboVacio()
  result.forma = interpretacion.forma
  result.infinitivo = interpretacion.infinitivo
  result.concepto = conceptoDeInfinitivo(ctx, interpretacion.infinitivo)
  result.tiempo = tiempoGr(interpretacion.tiempo)
  result.persona = personaGr(interpretacion.persona)
  result.numero = numeroGr(interpretacion.numero)

proc verboDesdePerifrasis(ctx: Contexto, perifrasis: InterpretacionPerifrasis): VerboRI =
  result = verboDesdeInterpretacion(ctx, perifrasis.principal)
  result.forma = perifrasis.texto
  result.tiempo = tiempoGr(perifrasis.tiempo)
  result.persona = personaGr(perifrasis.persona)
  result.numero = numeroGr(perifrasis.numero)

proc seleccionarInterpretacion(ctx: Contexto, interpretaciones: openArray[InterpretacionVerbal]): VerboRI =
  if interpretaciones.len == 0:
    return verboVacio()

  var conceptos: seq[string] = @[]
  for interpretacion in interpretaciones:
    let concepto = conceptoDeInfinitivo(ctx, interpretacion.infinitivo)
    if concepto notin conceptos:
      conceptos.add(concepto)

  var elegida = 0
  if conceptos.len > 1 and "venir" in conceptos:
    for i in 0 ..< interpretaciones.len:
      if conceptoDeInfinitivo(ctx, interpretaciones[i].infinitivo) == "venir":
        elegida = i
        break

  result = verboDesdeInterpretacion(ctx, interpretaciones[elegida])
  if conceptos.len > 1:
    for interpretacion in interpretaciones:
      let texto = interpretacion.infinitivo & "/" & interpretacion.tiempo
      if texto notin result.alternativas:
        result.alternativas.add(texto)

proc inferirSujeto(ctx: Contexto, verbo: VerboRI): Entidad =
  var concepto = ""
  var persona = pgNinguna
  var numero = ngNoAplica

  case verbo.persona
  of pgUno:
    concepto = "yo"
    persona = pgUno
    numero = if verbo.numero == ngPlural: ngPlural else: ngSingular
    if verbo.numero == ngPlural:
      concepto = "nosotros"
  of pgDos:
    concepto = if verbo.numero == ngPlural: "ustedes" else: "tu_usted"
    persona = pgDos
    numero = if verbo.numero == ngPlural: ngPlural else: ngSingular
    if verbo.numero == ngPlural:
      persona = pgTres
  of pgTres:
    concepto = if verbo.numero == ngPlural: "ellos_ellas" else: "el_ella"
    persona = pgTres
    numero = if verbo.numero == ngPlural: ngPlural else: ngSingular
  else:
    return entidadVacia()

  if concepto == "tu_usted" or concepto == "el_ella":
    persona = pgTres

  result = entidadDesdeConcepto(ctx, concepto, "", persona, numero)
  result.forma = if concepto == "tu_usted": "tú" else: concepto

proc esTransitivo(concepto: string): bool =
  concepto in ["querer", "ver", "enviar", "esperar", "escuchar", "visitar", "ser_estar"]

proc asignarEntidad(ri: var RepresentacionIntermedia, entidad: Entidad, cantidad: Option[CantidadRI], verboEncontrado, transitivo: bool) =
  if entidad.forma.len == 0:
    return

  var destino = entidad
  if cantidad.isSome:
    let ficha = cantidad.get()
    destino.numero = if ficha.valor > 1: ngPlural else: ngSingular

  if ri.sujeto.forma.len == 0:
    if verboEncontrado and transitivo and ri.objeto.forma.len == 0:
      ri.objeto = destino
    else:
      ri.sujeto = destino
  elif ri.objeto.forma.len == 0:
    ri.objeto = destino
  else:
    ri.motivosRetencion.add("Entidad adicional no representada: " & destino.forma)

proc tipoPorConcepto(concepto: string): TipoOracion =
  case concepto
  of "pregunta_si_no": toPreguntaSiNo
  of "pregunta_que": toPreguntaQue
  of "pregunta_cuando": toPreguntaCuando
  of "pregunta_donde": toPreguntaDonde
  of "pregunta_cuantos": toPreguntaCuantos
  of "pregunta_quien": toPreguntaQuien
  else: toAfirmacion

proc parseOracion*(ctx: Contexto, analisis: ResultadoAnalisis): ResultadoSintaxis =
  result = ResultadoSintaxis(estado: ceValido, motivo: "", ri: riVacia())
  var ri = result.ri

  var tieneInterrogativo = false
  var tieneSignoInterrogacion = false

  for token in analisis.tokens:
    let concepto = conceptoLexico(ctx, token.lexema)
    if concepto.startsWith("pregunta_"):
      ri.interrogativo = concepto
      tieneInterrogativo = true
      registrarPaso(ri, "interrogativo", token.lexema, concepto, "ok")
    if token.lexema == "?":
      tieneSignoInterrogacion = true

  if tieneInterrogativo:
    ri.tipo = tipoPorConcepto(ri.interrogativo)
  elif tieneSignoInterrogacion:
    ri.tipo = toPreguntaSiNo
  else:
    ri.tipo = toAfirmacion

  var cantidadPendiente = none(CantidadRI)
  var verboEncontrado = false
  var negadoPendiente = false
  var poseedorPendiente = ""

  var i = 0
  while i < analisis.tokens.len:
    let lexema = analisis.tokens[i].lexema

    if esParticula(lexema):
      if lexema == "no":
        negadoPendiente = true
      i += 1
      continue

    if esPosesivo(lexema):
      poseedorPendiente = conceptoPoseedor(lexema)
      if poseedorPendiente.len == 0:
        poseedorPendiente = lexema
      registrarPaso(ri, "posesion", lexema, poseedorPendiente, "pendiente")
      i += 1
      continue

    let numero = numeroEn(analisis, i)
    if numero.texto.len > 0:
      if numero.valor.isSome:
        cantidadPendiente = some(CantidadRI(
          valor: numero.valor.get(),
          texto: numero.texto,
          ambigua: numero.estado == enAmbiguo
        ))
        ri.cantidad = cantidadPendiente
        registrarPaso(ri, "cantidad", numero.texto, $numero.valor.get(), $numero.estado)
        if numero.estado == enAmbiguo:
          ri.motivosRetencion.add("Cantidad ambigua: " & numero.texto)
      else:
        ri.motivosRetencion.add("Cantidad no convertida: " & numero.texto)
      i = numero.hastaToken
      continue

    let perifrasis = perifrasisEn(analisis, i)
    if perifrasis.texto.len > 0:
      ri.verbo = verboDesdePerifrasis(ctx, perifrasis)
      ri.verbo.negado = negadoPendiente
      registrarPaso(ri, "verbo", perifrasis.texto, ri.verbo.concepto & "/" & $ri.verbo.tiempo, "ok")
      verboEncontrado = true
      i = perifrasis.hastaToken
      continue

    let entrada = analisisEn(analisis, i)
    let concepto = conceptoLexico(ctx, lexema)

    if entrada.interpretaciones.len > 0:
      if ri.verbo.forma.len == 0:
        ri.verbo = seleccionarInterpretacion(ctx, entrada.interpretaciones)
        ri.verbo.negado = negadoPendiente
        registrarPaso(ri, "verbo", lexema, ri.verbo.concepto & "/" & $ri.verbo.tiempo, "ok")
        if ri.verbo.alternativas.len > 0:
          registrarPaso(ri, "contexto", lexema, ri.verbo.concepto, "desambiguado")
      else:
        ri.motivosRetencion.add("Segundo verbo no representado: " & lexema)
      verboEncontrado = true
      i += 1
      continue

    if concepto.startsWith("pregunta_"):
      i += 1
      continue

    if concepto.len > 0:
      var entidad = entidadDesdeConcepto(ctx, concepto, lexema, pgNinguna, ngNoAplica)
      if formaPlural(ctx, lexema):
        entidad.numero = ngPlural
      if poseedorPendiente.len > 0:
        ri.posesion = some(PosesionRI(
          poseedor: poseedorPendiente,
          poseido: concepto
        ))
        registrarPaso(ri, "posesion", poseedorPendiente & " " & lexema, concepto, "ok")
        poseedorPendiente = ""
      asignarEntidad(ri, entidad, cantidadPendiente, verboEncontrado, esTransitivo(ri.verbo.concepto))
      registrarPaso(ri, "entidad", lexema, concepto, "ok")
      cantidadPendiente = none(CantidadRI)
      i += 1
      continue

    ri.motivosRetencion.add("Lexema desconocido: " & lexema)
    registrarPaso(ri, "entidad", lexema, "", "desconocido")
    i += 1

  if ri.verbo.forma.len == 0:
    if ri.posesion.isSome or ri.sujeto.forma.len > 0 or ri.objeto.forma.len > 0:
      registrarPaso(ri, "oracion", "", "nominal", "ok")
      result.ri = ri
      return
    result.estado = ceError
    result.motivo = "No se identifico un verbo en la oracion"
    result.ri = ri
    return

  if ri.sujeto.forma.len == 0:
    let inferido = inferirSujeto(ctx, ri.verbo)
    if inferido.concepto.len > 0:
      registrarPaso(ri, "sujeto", "", inferido.concepto, "inferido")
      ri.sujeto = inferido
    else:
      ri.motivosRetencion.add("No se pudo inferir el sujeto")

  if ri.sujeto.concepto.len == 0 and ri.sujeto.forma.len > 0:
    ri.motivosRetencion.add("Sujeto sin concepto documentado: " & ri.sujeto.forma)
  if ri.objeto.concepto.len == 0 and ri.objeto.forma.len > 0:
    ri.motivosRetencion.add("Objeto sin concepto documentado: " & ri.objeto.forma)

  if ri.motivosRetencion.len > 0:
    result.estado = ceRetendido
    result.motivo = ri.motivosRetencion.join("; ")
  else:
    result.estado = ceValido
    result.motivo = ""

  result.ri = ri
