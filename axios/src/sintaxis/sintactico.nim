import std/[options, strutils]
import db_connector/db_sqlite
import analisis_palabras
import base_datos
import corrector
import lexico
import morfologia
import normalizador
import numeros_en_texto
import perifrasis
import representacion_intermedia

type
  FormaConCategoria* = tuple[
    concepto: string,
    forma: string,
    estado: string,
    notas: string,
    categoria: string
  ]

  Contexto* = object
    formasEs*: seq[FormaConCategoria]
    reglasNormalizacion*: seq[tuple[clave, valor: string]]
    reglasSintaxis*: seq[tuple[clave, valor: string]]

  ResultadoSintaxis* = object
    estado*: EstadoCandidato
    motivo*: string
    ri*: RepresentacionIntermedia

  Parser = object
    ctx: Contexto
    analisis: ResultadoAnalisis
    pos: int
    ri: RepresentacionIntermedia
    tiempoAdverbial: TiempoGr
    interrogativoEsSujeto: bool
    interrogativoEsObjeto: bool
    cliticoObjeto: Option[Entidad]
    tieneSignoPregunta: bool
    negadoPorDeterminante: bool

  EstadoParser = object
    pos: int
    ri: RepresentacionIntermedia
    tiempoAdverbial: TiempoGr
    interrogativoEsSujeto: bool
    interrogativoEsObjeto: bool
    cliticoObjeto: Option[Entidad]
    tieneSignoPregunta: bool
    negadoPorDeterminante: bool

  ComplementoPost = object
    entidad: Entidad
    conPreposicion: bool
    esPronombre: bool


proc cargarContexto*(db: DbConn, versionId: string): Contexto =
  Contexto(
    formasEs: cargarFormasConCategoria(db, versionId, "es"),
    reglasNormalizacion: cargarReglasNormalizacion(db, versionId),
    reglasSintaxis: cargarReglasSintaxis(db, versionId)
  )


# ---------------------------------------------------------------------------
# Consultas dinamicas de reglas en SQLite (cero hardcoding)
# ---------------------------------------------------------------------------

proc buscarReglaEs(
  reglas: openArray[tuple[clave, valor: string]],
  clave: string
): string =
  for r in reglas:
    if r.clave == clave:
      return r.valor
  result = ""

proc buscarReglaPorPrefijo(
  ctx: Contexto,
  prefijo: string,
  lexema: string
): string =
  let limpio = normalizarBasico(lexema)
  let exacto = buscarReglaEs(ctx.reglasSintaxis, prefijo & limpio)
  if exacto.len > 0:
    return exacto

  let claveEntrada = crearClaveBusqueda(limpio, ctx.reglasNormalizacion)
  for r in ctx.reglasSintaxis:
    if r.clave.startsWith(prefijo):
      let suf = r.clave[prefijo.len .. ^1]
      if crearClaveBusqueda(suf, ctx.reglasNormalizacion) == claveEntrada:
        return r.valor
  result = ""

proc signoDeRegla(ctx: Contexto, sufijo: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.signo." & sufijo)

proc esSignoPreguntaApertura(ctx: Contexto, lexema: string): bool =
  let s = signoDeRegla(ctx, "pregunta.apertura")
  s.len > 0 and lexema == s

proc esSignoPreguntaCierre(ctx: Contexto, lexema: string): bool =
  let s = signoDeRegla(ctx, "pregunta.cierre")
  s.len > 0 and lexema == s

proc esSignoPunto(ctx: Contexto, lexema: string): bool =
  let s = signoDeRegla(ctx, "fin.punto")
  s.len > 0 and lexema == s

proc esSignoComa(ctx: Contexto, lexema: string): bool =
  let s = signoDeRegla(ctx, "separador.coma")
  s.len > 0 and lexema == s

proc valorArticulo(ctx: Contexto, lexema: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.articulo." & normalizarBasico(lexema))

proc valorPreposicion(ctx: Contexto, lexema: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.preposicion." & normalizarBasico(lexema))

proc valorNegacion(ctx: Contexto, lexema: string): string =
  buscarReglaPorPrefijo(ctx, "sintaxis.negacion.", lexema)

proc valorPosesivo(ctx: Contexto, lexema: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.posesivo." & normalizarBasico(lexema))

proc valorClitico(ctx: Contexto, lexema: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.clitico." & normalizarBasico(lexema))

proc valorValencia(ctx: Contexto, concepto: string): string =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.valencia." & concepto)

proc rasgosPronombre(ctx: Contexto, concepto: string): tuple[persona: PersonaGr, numero: NumeroGr] =
  let valor = buscarReglaEs(ctx.reglasSintaxis, "sintaxis.pronombre." & concepto)
  if valor.len == 0:
    return (pgNinguna, ngNoAplica)
  let partes = valor.split('|')
  if partes.len != 2:
    return (pgNinguna, ngNoAplica)
  let p =
    case partes[0]
    of "1": pgUno
    of "2": pgDos
    of "3": pgTres
    else: pgNinguna
  let n =
    case partes[1]
    of "singular": ngSingular
    of "plural": ngPlural
    else: ngNoAplica
  result = (p, n)

proc buscarAdverbio(ctx: Contexto, lexema: string): tuple[encontrado: bool, tiempo: TiempoGr] =
  let limpio = normalizarBasico(lexema)
  let claveEntrada = crearClaveBusqueda(limpio, ctx.reglasNormalizacion)
  for r in ctx.reglasSintaxis:
    let partes = r.clave.split('.')
    if partes.len == 4 and partes[0] == "sintaxis" and partes[1] == "adverbio":
      if partes[3] == limpio or
         crearClaveBusqueda(partes[3], ctx.reglasNormalizacion) == claveEntrada:
        let t =
          case r.valor
          of "preterito": tgPreterito
          of "futuro": tgFuturo
          of "presente": tgPresente
          else: tgDesconocido
        return (true, t)
  result = (false, tgDesconocido)

proc tipoPorInterrogativo(ctx: Contexto, concepto: string): TipoOracion =
  let valor = buscarReglaEs(ctx.reglasSintaxis, "sintaxis.interrogativo." & concepto)
  case valor
  of "que": toPreguntaQue
  of "cuando": toPreguntaCuando
  of "donde": toPreguntaDonde
  of "cuantos": toPreguntaCuantos
  of "quien": toPreguntaQuien
  else: toPreguntaSiNo

proc interrogativoActuaComoSujeto(ctx: Contexto, concepto: string): bool =
  buscarReglaEs(ctx.reglasSintaxis, "sintaxis.interrogativo.sujeto." & concepto) == "1"


# ---------------------------------------------------------------------------
# Conversion de rasgos gramaticales y busqueda lexica con plurales desde BD
# ---------------------------------------------------------------------------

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

proc buscarFormaPorCategoria(
  ctx: Contexto,
  forma: string,
  categoria: string,
  exactoSolo: bool
): Option[FormaConCategoria] =
  let limpio = normalizarBasico(forma)
  for f in ctx.formasEs:
    if categoria.len > 0 and f.categoria != categoria:
      continue
    if normalizarBasico(f.forma) == limpio:
      return some(f)

  if not exactoSolo:
    let claveEntrada = crearClaveBusqueda(limpio, ctx.reglasNormalizacion)
    for f in ctx.formasEs:
      if categoria.len > 0 and f.categoria != categoria:
        continue
      if crearClaveBusqueda(f.forma, ctx.reglasNormalizacion) == claveEntrada:
        return some(f)

  result = none(FormaConCategoria)

proc singularizarPalabra(ctx: Contexto, palabra: string): seq[string] =
  ## Genera candidatos singulares a partir de reglas sintaxis.plural.regla.* en SQLite.
  let limpia = normalizarBasico(palabra)
  for r in ctx.reglasSintaxis:
    if r.clave.startsWith("sintaxis.plural.regla."):
      let sufijo = r.clave["sintaxis.plural.regla.".len .. ^1]
      if sufijo.len > 0 and limpia.endsWith(sufijo) and limpia.len > sufijo.len:
        let candidato = limpia[0 ..< limpia.len - sufijo.len] & r.valor
        if candidato notin result:
          result.add(candidato)

proc buscarSustantivoUnico(
  ctx: Contexto,
  palabra: string
): Option[tuple[forma: FormaConCategoria, plural: bool]] =
  let directo = buscarFormaPorCategoria(ctx, palabra, "sustantivo", false)
  if directo.isSome:
    return some((forma: directo.get(), plural: false))

  for cand in singularizarPalabra(ctx, palabra):
    let hallado = buscarFormaPorCategoria(ctx, cand, "sustantivo", false)
    if hallado.isSome:
      return some((forma: hallado.get(), plural: true))

  result = none(tuple[forma: FormaConCategoria, plural: bool])

proc buscarSustantivoMultiPalabra(
  ctx: Contexto,
  palabras: openArray[string]
): Option[tuple[forma: FormaConCategoria, plural: bool]] =
  ## Permite reconocer entradas compuestas en BD como "ser vivo" / "seres vivos"
  ## o "territorio reclamado" / "territorios reclamados".
  let frase = palabras.join(" ")
  let directo = buscarFormaPorCategoria(ctx, frase, "sustantivo", false)
  if directo.isSome:
    return some((forma: directo.get(), plural: false))

  # Intentar singularizar cada palabra componente usando las reglas de BD.
  var grupos: seq[seq[string]] = @[]
  var algunaPlural = false
  for w in palabras:
    var opts = @[normalizarBasico(w)]
    for s in singularizarPalabra(ctx, w):
      if s notin opts:
        opts.add(s)
        algunaPlural = true
    grupos.add(opts)

  if not algunaPlural:
    return none(tuple[forma: FormaConCategoria, plural: bool])

  # Combinaciones (maximo 2-3 palabras) contra formas compuestas en BD.
  if grupos.len == 2:
    for a in grupos[0]:
      for b in grupos[1]:
        let comb = a & " " & b
        let hallado = buscarFormaPorCategoria(ctx, comb, "sustantivo", false)
        if hallado.isSome:
          return some((forma: hallado.get(), plural: true))
  elif grupos.len == 3:
    for a in grupos[0]:
      for b in grupos[1]:
        for c in grupos[2]:
          let comb = a & " " & b & " " & c
          let hallado = buscarFormaPorCategoria(ctx, comb, "sustantivo", false)
          if hallado.isSome:
            return some((forma: hallado.get(), plural: true))

  result = none(tuple[forma: FormaConCategoria, plural: bool])

proc formasDeConceptoEs(ctx: Contexto, concepto: string): seq[string] =
  for f in ctx.formasEs:
    if f.concepto == concepto and f.forma notin result:
      result.add(f.forma)

proc conceptoDeInfinitivo(ctx: Contexto, infinitivo: string): string =
  ## Busca el concepto de un infinitivo UNICAMENTE en SQLite (nunca inventa traduccion para "ir").
  let hallado = buscarFormaPorCategoria(ctx, infinitivo, "verbo", false)
  if hallado.isSome:
    return hallado.get().concepto
  result = ""

proc analisisEn(analisis: ResultadoAnalisis, indice: int): Option[AnalisisPalabra] =
  for entrada in analisis.palabras:
    if entrada.indiceToken == indice:
      return some(entrada)
  result = none(AnalisisPalabra)

proc numeroEn(analisis: ResultadoAnalisis, indice: int): Option[NumeroEnTexto] =
  for numero in analisis.numeros:
    if indice == numero.desdeToken:
      return some(numero)
  result = none(NumeroEnTexto)

proc perifrasisEn(analisis: ResultadoAnalisis, indice: int): Option[InterpretacionPerifrasis] =
  for perifrasis in analisis.perifrasis:
    if indice == perifrasis.desdeToken:
      return some(perifrasis)
  result = none(InterpretacionPerifrasis)


# ---------------------------------------------------------------------------
# Utilidades del Parser Descendente Recursivo
# ---------------------------------------------------------------------------

proc guardar(p: Parser): EstadoParser =
  EstadoParser(
    pos: p.pos,
    ri: p.ri,
    tiempoAdverbial: p.tiempoAdverbial,
    interrogativoEsSujeto: p.interrogativoEsSujeto,
    interrogativoEsObjeto: p.interrogativoEsObjeto,
    cliticoObjeto: p.cliticoObjeto,
    tieneSignoPregunta: p.tieneSignoPregunta,
    negadoPorDeterminante: p.negadoPorDeterminante
  )

proc restaurar(p: var Parser, e: EstadoParser) =
  p.pos = e.pos
  p.ri = e.ri
  p.tiempoAdverbial = e.tiempoAdverbial
  p.interrogativoEsSujeto = e.interrogativoEsSujeto
  p.interrogativoEsObjeto = e.interrogativoEsObjeto
  p.cliticoObjeto = e.cliticoObjeto
  p.tieneSignoPregunta = e.tieneSignoPregunta
  p.negadoPorDeterminante = e.negadoPorDeterminante

proc fin(p: Parser): bool =
  p.pos >= p.analisis.tokens.len

proc actual(p: Parser): Token =
  p.analisis.tokens[p.pos]

proc lexemaActual(p: Parser): string =
  if p.fin: "" else: p.actual.lexema

proc avanzar(p: var Parser) =
  if p.pos < p.analisis.tokens.len:
    inc p.pos

proc saltarComas(p: var Parser) =
  while not p.fin and esSignoComa(p.ctx, p.lexemaActual):
    p.avanzar()

proc concuerda(entidad: Entidad, verbo: VerboRI): bool =
  if entidad.persona == pgNinguna or verbo.persona == pgNinguna:
    return true
  entidad.persona == verbo.persona and entidad.numero == verbo.numero

proc agregarRetencionUnica(ri: var RepresentacionIntermedia, msg: string) =
  if msg.len > 0 and msg notin ri.motivosRetencion:
    ri.motivosRetencion.add(msg)

proc construirEntidad(
  ctx: Contexto,
  concepto, forma, categoria: string,
  persona: PersonaGr,
  numero: NumeroGr
): Entidad =
  result = entidadVacia()
  result.concepto = concepto
  result.forma = forma
  result.categoria = categoria
  result.persona = persona
  result.numero = numero
  if concepto.len > 0:
    result.alternativas = formasDeConceptoEs(ctx, concepto)


# ---------------------------------------------------------------------------
# Producciones de la gramatica BNF (Descendente Recursivo 1 a 1)
# ---------------------------------------------------------------------------

proc parseAdverbios(p: var Parser) =
  ## <adverbio>*
  while not p.fin:
    p.saltarComas()
    if p.fin or p.actual.tipo != tkPalabra:
      break
    let adv = buscarAdverbio(p.ctx, p.lexemaActual)
    if not adv.encontrado:
      break
    let lex = p.lexemaActual
    if adv.tiempo != tgDesconocido:
      p.tiempoAdverbial = adv.tiempo
    registrarPaso(p.ri, "adverbio", lex, $adv.tiempo, "ok")
    p.avanzar()

proc parseCantidad(p: var Parser): Option[CantidadRI] =
  ## <cantidad>
  if p.fin:
    return none(CantidadRI)
  let numOpt = numeroEn(p.analisis, p.pos)
  if numOpt.isNone:
    return none(CantidadRI)
  let num = numOpt.get()
  # No consumir "un"/"una" aislado aqui: se trata como determinante/articulo indefinido en SN.
  if num.estado == enAmbiguo and valorArticulo(p.ctx, num.texto).len > 0:
    return none(CantidadRI)

  if num.valor.isSome:
    let cant = CantidadRI(
      valor: num.valor.get(),
      texto: num.texto,
      ambigua: num.estado == enAmbiguo
    )
    registrarPaso(p.ri, "cantidad", num.texto, $cant.valor, $num.estado)
    p.pos = num.hastaToken
    return some(cant)
  else:
    agregarRetencionUnica(p.ri, "Cantidad invalida o fuera de rango: " & num.texto)
    registrarPaso(p.ri, "cantidad", num.texto, "", "retenida")
    p.pos = num.hastaToken
    return none(CantidadRI)

proc parsePosesivo(p: var Parser): Option[tuple[concepto, forma: string, plural: bool]] =
  ## <posesivo>
  if p.fin or p.actual.tipo != tkPalabra:
    return none(tuple[concepto, forma: string, plural: bool])
  let lex = p.lexemaActual
  let val = valorPosesivo(p.ctx, lex)
  if val.len == 0:
    return none(tuple[concepto, forma: string, plural: bool])
  let partes = val.split('|')
  if partes.len != 2:
    return none(tuple[concepto, forma: string, plural: bool])
  p.avanzar()
  registrarPaso(p.ri, "posesion", lex, partes[0], "ok")
  result = some((concepto: partes[0], forma: lex, plural: partes[1] == "plural"))

proc parsePronombre(p: var Parser, exactoSolo: bool = false): Option[Entidad] =
  ## <pronombre>
  if p.fin or p.actual.tipo != tkPalabra:
    return none(Entidad)
  let lex = p.lexemaActual
  let hallado = buscarFormaPorCategoria(p.ctx, lex, "pronombre", exactoSolo)
  if hallado.isNone:
    return none(Entidad)
  let f = hallado.get()
  let rasgos = rasgosPronombre(p.ctx, f.concepto)
  p.avanzar()
  let ent = construirEntidad(
    p.ctx, f.concepto, lex, "pronombre", rasgos.persona, rasgos.numero
  )
  registrarPaso(p.ri, "pronombre", lex, f.concepto, "ok")
  result = some(ent)

proc parseSustantivo(p: var Parser): Option[Entidad] =
  ## <sustantivo> (soporta entradas compuestas como "ser vivo" / "territorio reclamado"
  ## y plurales regulares/-es/-ces segun reglas en SQLite).
  if p.fin or p.actual.tipo != tkPalabra:
    return none(Entidad)

  # 1. Intentar entradas multipalabra (3 y luego 2 palabras) para mayor especificidad.
  for longitud in countdown(3, 2):
    if p.pos + longitud <= p.analisis.tokens.len:
      var palabras: seq[string] = @[]
      var todasPalabras = true
      for k in 0 ..< longitud:
        if p.analisis.tokens[p.pos + k].tipo != tkPalabra:
          todasPalabras = false
          break
        palabras.add(p.analisis.tokens[p.pos + k].lexema)
      if todasPalabras:
        let multi = buscarSustantivoMultiPalabra(p.ctx, palabras)
        if multi.isSome:
          let m = multi.get()
          let frase = palabras.join(" ")
          let num = if m.plural: ngPlural else: ngSingular
          p.pos += longitud
          let ent = construirEntidad(p.ctx, m.forma.concepto, frase, "sustantivo", pgTres, num)
          registrarPaso(p.ri, "sustantivo", frase, m.forma.concepto, "ok")
          return some(ent)

  # 2. Sustantivo de una palabra.
  let lex = p.lexemaActual
  let unico = buscarSustantivoUnico(p.ctx, lex)
  if unico.isNone:
    return none(Entidad)

  let u = unico.get()
  let num = if u.plural: ngPlural else: ngSingular
  p.avanzar()
  let ent = construirEntidad(p.ctx, u.forma.concepto, lex, "sustantivo", pgTres, num)
  registrarPaso(p.ri, "sustantivo", lex, u.forma.concepto, "ok")
  result = some(ent)

proc parseSintagmaNominal(p: var Parser): Option[Entidad] =
  ## <sintagma-nominal> ::= [ <determinante> ] [ <cantidad> ] <sustantivo>
  ##                      | <posesivo> [ <cantidad> ] <sustantivo>
  ##                      | <cantidad> <posesivo> <sustantivo>
  let marca = p.guardar()
  var detPlural = false
  var negDeterminante = false
  var posOpt = none(tuple[concepto, forma: string, plural: bool])
  var cantOpt = none(CantidadRI)

  # Determinante negativo (ningun / ninguna) o articulo o posesivo.
  if not p.fin and p.actual.tipo == tkPalabra:
    let negVal = valorNegacion(p.ctx, p.lexemaActual)
    if negVal == "determinante":
      negDeterminante = true
      registrarPaso(p.ri, "negacion_det", p.lexemaActual, "negado", "ok")
      p.avanzar()
    else:
      let artVal = valorArticulo(p.ctx, p.lexemaActual)
      if artVal.len > 0:
        detPlural = (artVal == "plural")
        p.avanzar()
      else:
        posOpt = p.parsePosesivo()

  # Cantidad opcional.
  if cantOpt.isNone:
    cantOpt = p.parseCantidad()

  # Posesivo opcional tras cantidad ("dos mis naves" / etc.).
  if posOpt.isNone:
    posOpt = p.parsePosesivo()

  # Nucleo nominal obligatorio.
  let sustOpt = p.parseSustantivo()
  if sustOpt.isNone:
    # Si se consumio una cantidad invalida (enNoConvertido), preservar la retencion y no tragarse tokens.
    let retenciones = p.ri.motivosRetencion
    p.restaurar(marca)
    if retenciones.len > p.ri.motivosRetencion.len:
      p.ri.motivosRetencion = retenciones
    return none(Entidad)

  var ent = sustOpt.get()
  if detPlural or (posOpt.isSome and posOpt.get().plural):
    ent.numero = ngPlural
  if cantOpt.isSome:
    ent.cantidad = cantOpt
    if cantOpt.get().valor > 1:
      ent.numero = ngPlural
  if posOpt.isSome:
    ent.posesion = some(PosesionRI(
      poseedorConcepto: posOpt.get().concepto,
      poseedorForma: posOpt.get().forma
    ))
  if negDeterminante:
    p.negadoPorDeterminante = true

  result = some(ent)

proc parseSujetoPreverbal(p: var Parser): Option[Entidad] =
  ## <sujeto-preverbal> ::= <pronombre> | <sintagma-nominal>
  # 1. Pronombre con coincidencia exacta primero (tú, él, yo, nosotros, ustedes, ellos).
  let pronExacto = p.parsePronombre(exactoSolo = true)
  if pronExacto.isSome:
    return pronExacto

  # 2. Sintagma nominal (resuelve "tu planeta", "el mensaje", "quince naves", "nuestro mundo").
  let sn = p.parseSintagmaNominal()
  if sn.isSome:
    return sn

  # 3. Pronombre sin tilde (resuelve "tu quieres agua", "el envio el mensaje").
  result = p.parsePronombre(exactoSolo = false)

proc parsePerifrasis(p: var Parser): Option[VerboRI] =
  ## <perifrasis> ::= <auxiliar-ir> <enlace-a> <infinitivo>
  if p.fin:
    return none(VerboRI)
  let perOpt = perifrasisEn(p.analisis, p.pos)
  if perOpt.isNone:
    return none(VerboRI)
  let per = perOpt.get()
  var v = verboVacio()
  v.forma = per.texto
  v.infinitivo = per.principal.infinitivo
  v.concepto = conceptoDeInfinitivo(p.ctx, per.principal.infinitivo)
  v.tiempo = tiempoGr(per.tiempo)
  v.persona = personaGr(per.persona)
  v.numero = numeroGr(per.numero)
  p.pos = per.hastaToken
  registrarPaso(p.ri, "perifrasis", per.texto, v.concepto & "/" & $v.tiempo, "ok")
  if v.concepto.len == 0:
    agregarRetencionUnica(p.ri, "Verbo sin traduccion documentada: " & v.infinitivo)
  result = some(v)

proc seleccionarInterpretacionVerbal(
  p: var Parser,
  lexema: string,
  interps: openArray[InterpretacionVerbal],
  sujetoConocido: Option[Entidad]
): VerboRI =
  var candidatas: seq[InterpretacionVerbal] = @[]
  for it in interps:
    if it.tiempo != "infinitivo":
      candidatas.add(it)
  if candidatas.len == 0:
    for it in interps:
      candidatas.add(it)

  # 1. Filtrar por concordancia con sujeto conocido si existe.
  if sujetoConocido.isSome and sujetoConocido.get().persona != pgNinguna:
    var concordantes: seq[InterpretacionVerbal] = @[]
    let s = sujetoConocido.get()
    for it in candidatas:
      if personaGr(it.persona) == s.persona and numeroGr(it.numero) == s.numero:
        concordantes.add(it)
    if concordantes.len > 0:
      candidatas = concordantes

  # 2. Filtrar por adverbio temporal ("ayer", "antes", "manana", "hoy").
  if p.tiempoAdverbial != tgDesconocido:
    var porTiempo: seq[InterpretacionVerbal] = @[]
    for it in candidatas:
      if tiempoGr(it.tiempo) == p.tiempoAdverbial:
        porTiempo.add(it)
    if porTiempo.len > 0:
      candidatas = porTiempo
      registrarPaso(p.ri, "desambiguacion_tiempo", lexema, $p.tiempoAdverbial, "ok")

  # 3. Distinguir verbos documentados vs no documentados (ej. ser vs ir en fui/fuimos).
  var documentadas: seq[InterpretacionVerbal] = @[]
  var noDocumentadas: seq[InterpretacionVerbal] = @[]
  for it in candidatas:
    if conceptoDeInfinitivo(p.ctx, it.infinitivo).len > 0:
      documentadas.add(it)
    else:
      noDocumentadas.add(it)

  # Si hay preposicion direccional justo despues ("fuimos al hogar"), la lectura es "ir" (no documentado).
  let sigEsDireccion =
    (not p.fin) and p.actual.tipo == tkPalabra and
    valorPreposicion(p.ctx, p.lexemaActual) == "direccion"

  var elegida: InterpretacionVerbal
  if documentadas.len > 0 and noDocumentadas.len > 0 and sigEsDireccion:
    elegida = noDocumentadas[0]
    agregarRetencionUnica(
      p.ri,
      "El verbo '" & elegida.infinitivo & "' no tiene traduccion documentada en el manual (forma ambigua: " & lexema & ")"
    )
    registrarPaso(p.ri, "contexto", lexema, elegida.infinitivo, "retenida")
  elif documentadas.len > 0:
    elegida = documentadas[0]
  else:
    elegida = candidatas[0]
    agregarRetencionUnica(
      p.ri,
      "El verbo '" & elegida.infinitivo & "' no tiene traduccion documentada en el manual"
    )
    registrarPaso(p.ri, "verbo", lexema, elegida.infinitivo, "retenida")

  result = verboVacio()
  result.forma = lexema
  result.infinitivo = elegida.infinitivo
  result.concepto = conceptoDeInfinitivo(p.ctx, elegida.infinitivo)
  result.tiempo = tiempoGr(elegida.tiempo)
  result.persona = personaGr(elegida.persona)
  result.numero = numeroGr(elegida.numero)

  if candidatas.len > 1:
    for it in candidatas:
      let etiqueta = it.infinitivo & "/" & it.tiempo & "/" & $it.persona & "/" & it.numero
      if etiqueta notin result.alternativas:
        result.alternativas.add(etiqueta)

proc parseFormaVerbal(p: var Parser, sujetoConocido: Option[Entidad]): Option[VerboRI] =
  ## <forma-verbal>
  if p.fin or p.actual.tipo != tkPalabra:
    return none(VerboRI)
  let entOpt = analisisEn(p.analisis, p.pos)
  if entOpt.isNone or entOpt.get().interpretaciones.len == 0:
    return none(VerboRI)
  let lex = p.lexemaActual
  let interps = entOpt.get().interpretaciones
  p.avanzar()
  let v = p.seleccionarInterpretacionVerbal(lex, interps, sujetoConocido)
  registrarPaso(p.ri, "verbo", lex, v.concepto & "/" & $v.tiempo, "ok")
  result = some(v)

proc parseFormaVerbalCompuesta(p: var Parser, sujetoConocido: Option[Entidad]): Option[VerboRI] =
  ## <forma-verbal-compuesta> ::= <perifrasis> | <forma-verbal>
  let per = p.parsePerifrasis()
  if per.isSome:
    return per
  result = p.parseFormaVerbal(sujetoConocido)

proc parseNucleoVerbal(p: var Parser, sujetoConocido: Option[Entidad]): Option[VerboRI] =
  ## <nucleo-verbal> ::= [ <negacion> ] [ <clitico> ] <forma-verbal-compuesta>
  let marca = p.guardar()
  var negado = false
  var cliticoOpt = none(Entidad)

  if not p.fin and p.actual.tipo == tkPalabra:
    if valorNegacion(p.ctx, p.lexemaActual) == "adverbio":
      negado = true
      registrarPaso(p.ri, "negacion", p.lexemaActual, "negado", "ok")
      p.avanzar()

  # Clitico opcional solo si va seguido de una forma verbal.
  if not p.fin and p.actual.tipo == tkPalabra:
    let clitConcepto = valorClitico(p.ctx, p.lexemaActual)
    if clitConcepto.len > 0:
      let lexClit = p.lexemaActual
      let rasgos = rasgosPronombre(p.ctx, clitConcepto)
      let subMarca = p.guardar()
      p.avanzar()
      let pruebaVerbo = p.parseFormaVerbalCompuesta(sujetoConocido)
      if pruebaVerbo.isSome:
        var v = pruebaVerbo.get()
        v.negado = v.negado or negado
        cliticoOpt = some(construirEntidad(
          p.ctx, clitConcepto, lexClit, "pronombre", rasgos.persona, rasgos.numero
        ))
        p.cliticoObjeto = cliticoOpt
        registrarPaso(p.ri, "clitico", lexClit, clitConcepto, "ok")
        return some(v)
      else:
        p.restaurar(subMarca)

  let fv = p.parseFormaVerbalCompuesta(sujetoConocido)
  if fv.isNone:
    p.restaurar(marca)
    return none(VerboRI)

  var v = fv.get()
  v.negado = v.negado or negado
  result = some(v)

proc parseSintagmaInterrogativo(p: var Parser): bool =
  ## <sintagma-interrogativo> ::= [ <preposicion> ] <interrogativo>
  let marca = p.guardar()
  var conPrep = false

  if not p.fin and p.actual.tipo == tkPalabra:
    if valorPreposicion(p.ctx, p.lexemaActual).len > 0:
      conPrep = true
      p.avanzar()

  if p.fin or p.actual.tipo != tkPalabra:
    p.restaurar(marca)
    return false

  let lex = p.lexemaActual
  let hallado = buscarFormaPorCategoria(p.ctx, lex, "interrogativo", false)
  if hallado.isNone:
    p.restaurar(marca)
    return false

  let f = hallado.get()
  p.avanzar()
  p.ri.interrogativo = f.concepto
  p.ri.tipo = tipoPorInterrogativo(p.ctx, f.concepto)
  registrarPaso(p.ri, "interrogativo", lex, f.concepto, "ok")

  if interrogativoActuaComoSujeto(p.ctx, f.concepto):
    if conPrep:
      p.interrogativoEsObjeto = true
    else:
      p.interrogativoEsSujeto = true
  elif p.ri.tipo == toPreguntaQue:
    p.interrogativoEsObjeto = true

  result = true

proc parseComplementoUno(p: var Parser): Option[ComplementoPost] =
  ## [ <preposicion> ] ( <pronombre> | <sintagma-nominal> )
  let marca = p.guardar()
  var conPrep = false

  if not p.fin and p.actual.tipo == tkPalabra:
    if valorPreposicion(p.ctx, p.lexemaActual).len > 0:
      conPrep = true
      p.avanzar()

  let pronEx = p.parsePronombre(exactoSolo = true)
  if pronEx.isSome:
    return some(ComplementoPost(entidad: pronEx.get(), conPreposicion: conPrep, esPronombre: true))

  let sn = p.parseSintagmaNominal()
  if sn.isSome:
    return some(ComplementoPost(entidad: sn.get(), conPreposicion: conPrep, esPronombre: false))

  let pronFlex = p.parsePronombre(exactoSolo = false)
  if pronFlex.isSome:
    return some(ComplementoPost(entidad: pronFlex.get(), conPreposicion: conPrep, esPronombre: true))

  let retenciones = p.ri.motivosRetencion
  p.restaurar(marca)
  if retenciones.len > p.ri.motivosRetencion.len:
    p.ri.motivosRetencion = retenciones
  result = none(ComplementoPost)

proc parseComplementosPostverbales(
  p: var Parser,
  verbo: VerboRI,
  tieneSujetoPre: bool
) =
  ## <complementos-postverbales> ::= <sujeto-postverbal> <objeto>
  ##                               | <objeto> <sujeto-postverbal>
  ##                               | <sujeto-postverbal>
  ##                               | <objeto>
  p.parseAdverbios()

  var lista: seq[ComplementoPost] = @[]
  while not p.fin:
    let comp = p.parseComplementoUno()
    if comp.isNone:
      break
    lista.add(comp.get())
    p.parseAdverbios()

  let valencia = valorValencia(p.ctx, verbo.concepto)
  let sujetoYaPresente = tieneSujetoPre or p.interrogativoEsSujeto

  if lista.len == 0:
    return

  if lista.len == 1:
    let c = lista[0]
    if sujetoYaPresente:
      p.ri.objeto = c.entidad
    elif c.conPreposicion:
      p.ri.objeto = c.entidad
    elif p.interrogativoEsObjeto:
      p.ri.sujeto = c.entidad
    elif valencia == "intransitivo":
      p.ri.sujeto = c.entidad
    elif valencia == "copulativo":
      if p.ri.tipo == toPreguntaDonde or (c.esPronombre and concuerda(c.entidad, verbo)):
        p.ri.sujeto = c.entidad
      else:
        p.ri.objeto = c.entidad
    else:
      # Verbo transitivo (o nuevo de semana 2): pronombre concordante -> sujeto; sustantivo -> objeto.
      if c.esPronombre and concuerda(c.entidad, verbo):
        p.ri.sujeto = c.entidad
      else:
        p.ri.objeto = c.entidad
  else:
    let c1 = lista[0]
    let c2 = lista[1]
    if not sujetoYaPresente:
      if (not c1.conPreposicion) and concuerda(c1.entidad, verbo):
        p.ri.sujeto = c1.entidad
        p.ri.objeto = c2.entidad
      elif (not c2.conPreposicion) and concuerda(c2.entidad, verbo):
        p.ri.objeto = c1.entidad
        p.ri.sujeto = c2.entidad
      else:
        p.ri.objeto = c1.entidad
        agregarRetencionUnica(p.ri, "Complemento adicional no representado: " & c2.entidad.forma)
    else:
      p.ri.objeto = c1.entidad
      agregarRetencionUnica(p.ri, "Entidad adicional no representada: " & c2.entidad.forma)

    for idx in 2 ..< lista.len:
      agregarRetencionUnica(p.ri, "Entidad adicional no representada: " & lista[idx].entidad.forma)

proc reajustarVerboConContextoFinal(p: var Parser) =
  ## Si el sujeto o un adverbio temporal aparecio despues del verbo, re-evalúa
  ## la seleccion temporal/concordancia para formas ambiguas (ej. "hablamos ayer").
  if p.ri.verbo.forma.len == 0 or p.ri.verbo.concepto.len == 0 or p.ri.verbo.alternativas.len == 0:
    return
  if p.tiempoAdverbial == tgDesconocido and p.ri.sujeto.persona == pgNinguna:
    return

  for ap in p.analisis.palabras:
    if ap.token.lexema == p.ri.verbo.forma and ap.interpretaciones.len > 1:
      let sujetoOpt =
        if p.ri.sujeto.concepto.len > 0: some(p.ri.sujeto)
        else: none(Entidad)
      let negActual = p.ri.verbo.negado
      var v = p.seleccionarInterpretacionVerbal(ap.token.lexema, ap.interpretaciones, sujetoOpt)
      v.negado = negActual
      p.ri.verbo = v
      break

proc parseClausulaInterrogativa(p: var Parser): bool =
  let marca = p.guardar()

  # Conservar la preposicion inicial del interrogativo.
  let preposicionInicial =
    if not p.fin and p.actual.tipo == tkPalabra and
       valorPreposicion(p.ctx, p.lexemaActual).len > 0:
      p.lexemaActual
    else:
      ""

  if not p.parseSintagmaInterrogativo():
    return false

  p.parseAdverbios()

  # Rama 1: interrogativo seguido directamente del verbo.
  let marcaVerbo = p.guardar()
  let verboDirecto = p.parseNucleoVerbal(none(Entidad))

  if verboDirecto.isSome:
    p.ri.verbo = verboDirecto.get()
    p.parseComplementosPostverbales(p.ri.verbo, false)
    p.parseAdverbios()
    return true

  p.restaurar(marcaVerbo)

  # Rama 2 y 3: interrogativo seguido de una entidad.
  let entPre = p.parseSujetoPreverbal()

  if entPre.isNone:
    p.restaurar(marca)
    return false

  let ent = entPre.get()

  # Identificar el sustantivo que forma parte del interrogativo.
  let esSustantivoInterrogado =
    ent.categoria == "sustantivo" and
    p.ri.tipo in {toPreguntaQue, toPreguntaCuantos}

  # Un sustantivo interrogado con preposicion no debe
  # utilizarse como sujeto para seleccionar el verbo.
  let grupoInterrogadoConPrep =
    preposicionInicial.len > 0 and
    esSustantivoInterrogado

  let sujetoParaVerbo =
    if grupoInterrogadoConPrep:
      none(Entidad)
    else:
      some(ent)

  p.parseAdverbios()

  let verboConPre = p.parseNucleoVerbal(sujetoParaVerbo)

  if verboConPre.isNone:
    p.restaurar(marca)
    return false

  p.ri.verbo = verboConPre.get()

  # Retener estructuras que la RI actual no puede representar.
  if grupoInterrogadoConPrep:
    let grupo =
      preposicionInicial & " " &
      p.ri.interrogativo & " " & ent.forma

    agregarRetencionUnica(
      p.ri,
      "Complemento interrogativo preposicional no representable: " &
      grupo
    )

    registrarPaso(
      p.ri,
      "complemento_interrogativo",
      grupo,
      ent.concepto,
      "retenida"
    )

    p.interrogativoEsSujeto = false
    p.interrogativoEsObjeto = true

    p.parseComplementosPostverbales(p.ri.verbo, false)
    p.parseAdverbios()

    return true

  let valencia = valorValencia(
    p.ctx,
    p.ri.verbo.concepto
  )

  # Conservar el comportamiento de las preguntas soportadas.
  if esSustantivoInterrogado and valencia == "transitivo":
    p.ri.objeto = ent
    p.parseComplementosPostverbales(p.ri.verbo, false)
  else:
    p.ri.sujeto = ent
    p.parseComplementosPostverbales(p.ri.verbo, true)

  p.parseAdverbios()
  result = true

proc parseClausulaDeclarativa(p: var Parser): bool =
  ## [ <adverbio> ] <sujeto-preverbal> [ <adverbio> ] <nucleo-verbal> [ <complementos-postverbales> ]
  ## | [ <adverbio> ] <nucleo-verbal> [ <complementos-postverbales> ]
  let marca = p.guardar()
  p.parseAdverbios()

  # Rama 1: con sujeto preverbal.
  let marcaPre = p.guardar()
  let sujPre = p.parseSujetoPreverbal()
  if sujPre.isSome:
    p.parseAdverbios()
    let vOpt = p.parseNucleoVerbal(sujPre)
    if vOpt.isSome:
      p.ri.sujeto = sujPre.get()
      p.ri.verbo = vOpt.get()
      p.parseComplementosPostverbales(p.ri.verbo, true)
      p.parseAdverbios()
      return true
  p.restaurar(marcaPre)

  # Rama 2: verbo inicial (sujeto tacito o postverbal).
  let vSinPre = p.parseNucleoVerbal(none(Entidad))
  if vSinPre.isSome:
    p.ri.verbo = vSinPre.get()
    p.parseComplementosPostverbales(p.ri.verbo, false)
    p.parseAdverbios()
    return true

  p.restaurar(marca)
  result = false

proc parsePregunta(p: var Parser): bool =
  ## <pregunta> ::= [ "¿" ] ( <clausula-interrogativa> | <clausula-si-no> ) [ "?" ]
  let marca = p.guardar()
  var tieneApertura = false

  if not p.fin and esSignoPreguntaApertura(p.ctx, p.lexemaActual):
    tieneApertura = true
    p.tieneSignoPregunta = true
    p.avanzar()

  var ok = p.parseClausulaInterrogativa()
  var esInterrogativa = ok

  if not ok:
    ok = p.parseClausulaDeclarativa()

  if not ok:
    p.restaurar(marca)
    return false

  var tieneCierre = false
  if not p.fin and esSignoPreguntaCierre(p.ctx, p.lexemaActual):
    tieneCierre = true
    p.tieneSignoPregunta = true
    p.avanzar()

  if not esInterrogativa and not tieneApertura and not tieneCierre:
    # No es pregunta; dejar que parseAfirmacion la maneje.
    p.restaurar(marca)
    return false

  if not esInterrogativa:
    p.ri.tipo = toPreguntaSiNo

  result = true

proc parseAfirmacion(p: var Parser): bool =
  ## <afirmacion> ::= <clausula-declarativa> [ "." ]
  let marca = p.guardar()
  if not p.parseClausulaDeclarativa():
    p.restaurar(marca)
    return false

  if not p.fin and esSignoPunto(p.ctx, p.lexemaActual):
    p.avanzar()

  p.ri.tipo = toAfirmacion
  result = true

proc parseFraseNominalAislada(p: var Parser): bool =
  ## <frase-nominal-aislada> ::= <sintagma-nominal> [ "." ]
  let marca = p.guardar()
  let sn = p.parseSintagmaNominal()
  if sn.isNone:
    p.restaurar(marca)
    return false

  p.ri.sujeto = sn.get()
  if not p.fin and esSignoPunto(p.ctx, p.lexemaActual):
    p.avanzar()

  registrarPaso(p.ri, "oracion", p.ri.sujeto.forma, "nominal", "ok")
  result = true


# ---------------------------------------------------------------------------
# Post-procesamiento semantico (sujeto tacito, clusividad, cliticos, desconocidas)
# ---------------------------------------------------------------------------

proc inferirSujetoDesdeBD(ctx: Contexto, verbo: VerboRI): Entidad =
  let pStr =
    case verbo.persona
    of pgUno: "1"
    of pgDos: "2"
    of pgTres: "3"
    else: ""
  let nStr =
    case verbo.numero
    of ngSingular: "singular"
    of ngPlural: "plural"
    else: ""

  if pStr.len == 0 or nStr.len == 0:
    return entidadVacia()

  let concepto = buscarReglaEs(
    ctx.reglasSintaxis,
    "sintaxis.sujeto_tacito." & pStr & "." & nStr
  )
  if concepto.len == 0:
    return entidadVacia()

  let rasgos = rasgosPronombre(ctx, concepto)
  let formas = formasDeConceptoEs(ctx, concepto)
  let forma = if formas.len > 0: formas[0] else: concepto
  result = construirEntidad(ctx, concepto, forma, "pronombre", rasgos.persona, rasgos.numero)

proc aplicarClusividadYPosesionTercera(ctx: Contexto, ri: var RepresentacionIntermedia) =

  let objEsSegunda =
    ri.objeto.persona == pgDos or
    ri.objeto.concepto == buscarReglaEs(ctx.reglasSintaxis, "sintaxis.sujeto_tacito.2.singular") or
    ri.objeto.concepto == buscarReglaEs(ctx.reglasSintaxis, "sintaxis.sujeto_tacito.2.plural")

  let conceptoNosotros = buscarReglaEs(ctx.reglasSintaxis, "sintaxis.sujeto_tacito.1.plural")
    # Consultar la politica de clusividad almacenada en SQLite.
  var valorClusividad = ""

  if objEsSegunda:
    valorClusividad = buscarReglaEs(
      ctx.reglasSintaxis,
      "sintaxis.clusividad.objeto_segunda"
    )

  if valorClusividad.len == 0:
    valorClusividad = buscarReglaEs(
      ctx.reglasSintaxis,
      "sintaxis.clusividad.tiempo." & $ri.verbo.tiempo
    )

  if valorClusividad.len == 0:
    valorClusividad = buscarReglaEs(
      ctx.reglasSintaxis,
      "sintaxis.clusividad.defecto"
    )

  let clus =
    case valorClusividad
    of "exclusivo": clExclusivo
    of "inclusivo": clInclusivo
    else: clNoAplica

  if clus == clNoAplica and conceptoNosotros.len > 0:
    if ri.sujeto.concepto == conceptoNosotros or
       (ri.sujeto.posesion.isSome and
        ri.sujeto.posesion.get().poseedorConcepto == conceptoNosotros) or
       (ri.objeto.posesion.isSome and
        ri.objeto.posesion.get().poseedorConcepto == conceptoNosotros):
      agregarRetencionUnica(
        ri,
        "No existe una regla valida de clusividad en SQLite"
      )

  if conceptoNosotros.len > 0:
    if ri.sujeto.concepto == conceptoNosotros:
      ri.sujeto.clusividad = clus
    if ri.sujeto.posesion.isSome and ri.sujeto.posesion.get().poseedorConcepto == conceptoNosotros:
      ri.sujeto.clusividad = clus
    if ri.objeto.posesion.isSome and ri.objeto.posesion.get().poseedorConcepto == conceptoNosotros:
      ri.objeto.clusividad = clus

  # Refinar posesivo de 3a persona (su/sus) cuando el sujeto explicito es 3a plural (ellos/ustedes).
  let conceptoTerceraSg = buscarReglaEs(ctx.reglasSintaxis, "sintaxis.sujeto_tacito.3.singular")
  if conceptoTerceraSg.len > 0 and
     ri.sujeto.persona == pgTres and ri.sujeto.numero == ngPlural and
     ri.sujeto.categoria == "pronombre" and
     ri.objeto.posesion.isSome and
     ri.objeto.posesion.get().poseedorConcepto == conceptoTerceraSg:
    var pos = ri.objeto.posesion.get()
    pos.poseedorConcepto = ri.sujeto.concepto
    ri.objeto.posesion = some(pos)

proc registrarPalabrasDesconocidas(p: var Parser) =
  for ap in p.analisis.palabras:
    if ap.correccion.estado == ecDesconocida:
      let lex = ap.token.lexema
      # Verificar si igualmente fue reconocida como forma lexica/gramatical en BD.
      let esLex =
        buscarSustantivoUnico(p.ctx, lex).isSome or
        buscarFormaPorCategoria(p.ctx, lex, "", false).isSome or
        valorArticulo(p.ctx, lex).len > 0 or
        valorPreposicion(p.ctx, lex).len > 0 or
        valorNegacion(p.ctx, lex).len > 0 or
        valorPosesivo(p.ctx, lex).len > 0 or
        valorClitico(p.ctx, lex).len > 0 or
        buscarAdverbio(p.ctx, lex).encontrado or
        ap.interpretaciones.len > 0
      if not esLex:
        agregarRetencionUnica(p.ri, "Palabra desconocida sin respaldo en el manual: " & lex)
        registrarPaso(p.ri, "lexico", lex, "", "desconocido")

proc parseOracion*(ctx: Contexto, analisis: ResultadoAnalisis): ResultadoSintaxis =
  result = ResultadoSintaxis(estado: ceValido, motivo: "", ri: riVacia())

  if analisis.tokens.len == 0:
    result.estado = ceError
    result.motivo = "Entrada vacia"
    return

  var p = Parser(
    ctx: ctx,
    analisis: analisis,
    pos: 0,
    ri: riVacia(),
    tiempoAdverbial: tgDesconocido,
    interrogativoEsSujeto: false,
    interrogativoEsObjeto: false,
    cliticoObjeto: none(Entidad),
    tieneSignoPregunta: false,
    negadoPorDeterminante: false
  )

  # Detectar palabras desconocidas desde el analisis previo (nunca inventar).
  p.registrarPalabrasDesconocidas()

  # <oracion> ::= <pregunta> | <afirmacion> | <frase-nominal-aislada>
  var reconocida = p.parsePregunta()
  if not reconocida:
    reconocida = p.parseAfirmacion()
  if not reconocida:
    reconocida = p.parseFraseNominalAislada()

  # Revalidar signos finales sobrantes (como ? o .) o tokens no consumidos.
  if reconocida and not p.fin:
    var sobrantes: seq[string] = @[]
    for i in p.pos ..< analisis.tokens.len:
      sobrantes.add(analisis.tokens[i].lexema)
    agregarRetencionUnica(
      p.ri,
      "Estructura sintactica no reconocida a partir de: " & sobrantes.join(" ")
    )
    registrarPaso(p.ri, "sintaxis", sobrantes.join(" "), "", "retenida")

  if not reconocida:
    if p.ri.motivosRetencion.len > 0:
      result.estado = ceRetendido
      result.motivo = p.ri.motivosRetencion.join("; ")
    else:
      result.estado = ceError
      result.motivo = "No se reconocio una estructura sintactica valida segun la BNF"
    result.ri = p.ri
    return

    # Comprobar que el clitico no se pierda durante el analisis.
  if p.cliticoObjeto.isSome:
    let clitico = p.cliticoObjeto.get()

    if p.ri.objeto.concepto.len == 0:
      p.ri.objeto = clitico

    elif p.ri.objeto.categoria != "pronombre":
      agregarRetencionUnica(
        p.ri,
        "No se puede representar el clitico " &
        clitico.forma & " junto con el objeto " &
        p.ri.objeto.forma
      )

      registrarPaso(
        p.ri,
        "clitico",
        clitico.forma,
        p.ri.objeto.forma,
        "retenida"
      )

  # Reajustar interpretacion verbal ambigua con el contexto final (sujeto / adverbios).
  p.reajustarVerboConContextoFinal()

  # Reajustar interpretacion verbal ambigua con el contexto final (sujeto / adverbios).
  p.reajustarVerboConContextoFinal()

  # Aplicar negacion proveniente de determinantes negativos ("ninguna nave", "ningun ciclo").
  if p.negadoPorDeterminante and p.ri.verbo.forma.len > 0:
    p.ri.verbo.negado = true

  # Si existe verbo y no hay sujeto explicito ni interrogativo-sujeto, inferir sujeto tacito.
  if p.ri.verbo.forma.len > 0:
    if p.ri.sujeto.concepto.len == 0:
      if p.interrogativoEsSujeto:
        p.ri.sujeto = construirEntidad(
          ctx, p.ri.interrogativo, p.ri.interrogativo, "interrogativo", pgTres, ngSingular
        )
        registrarPaso(p.ri, "sujeto", p.ri.interrogativo, "interrogativo_sujeto", "ok")
      else:
        let inferido = inferirSujetoDesdeBD(ctx, p.ri.verbo)
        if inferido.concepto.len > 0:
          p.ri.sujeto = inferido
          registrarPaso(p.ri, "sujeto", "", inferido.concepto, "inferido")
        else:
          agregarRetencionUnica(p.ri, "No se pudo inferir el sujeto obligatorio")

  # Resolver clusividad semantica y correferencia posesiva de 3a persona desde BD.
  aplicarClusividadYPosesionTercera(ctx, p.ri)

  if p.ri.motivosRetencion.len > 0:
    result.estado = ceRetendido
    result.motivo = p.ri.motivosRetencion.join("; ")
  else:
    result.estado = ceValido
    result.motivo = ""

  result.ri = p.ri
