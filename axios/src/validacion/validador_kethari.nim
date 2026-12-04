import std/[options, strutils, unicode]
import db_connector/db_sqlite
import base_datos
import datos_destino

type
  TipoTokenKethari* = enum
    tkKethNumero
    tkKethInterrogativo
    tkKethPronombre
    tkKethSustantivo
    tkKethVerbo
    tkKethParticulaPregunta
    tkKethDesconocido
    tkKethInvalido

  TokenKethari* = object
    tipo*: TipoTokenKethari
    lexema*: string
    raiz*: string
    concepto*: string
    esPlural*: bool
    esNegado*: bool
    tiempo*: string
    valorNumerico*: Option[int]
    inicio*: int
    fin*: int

  ValidadorKethari* = object
    formas*: seq[tuple[concepto, forma, estado, notas, categoria: string]]
    reglas*: seq[ReglaDestino]
    sistema*: SistemaNumerico

  ResultadoValidacion* = object
    valido*: bool
    idioma*: string
    motivo*: string
    tokens*: seq[TokenKethari]
    estructura*: string

  EstadoAFDKeth = enum
    ekInicio
    ekPalabra
    ekGuion
    ekCompuesto
    ekInvalido

  ParserKeth = object
    val: ValidadorKethari
    tokens: seq[TokenKethari]
    pos: int
    errorMsg: string
    tieneInterrogativo: bool
    interrogativoEsSujeto: bool
    tieneSujeto: bool
    tieneObjeto: bool
    tieneVerbo: bool
    esPregunta: bool


proc cargarValidadorKethari*(db: DbConn, versionId: string): ValidadorKethari =
  ValidadorKethari(
    formas: cargarFormasConCategoria(db, versionId, "kethari"),
    reglas: cargarReglasDestino(db, versionId, "kethari"),
    sistema: cargarSistemaNumerico(db, versionId, "kethari")
  )


proc reglaKeth(val: ValidadorKethari, clave: string): string =
  buscarRegla(val.reglas, clave)


proc esLetraMinusculaKeth(r: Rune): bool =
  r.isAlpha and r == r.toLower()


proc separadorRune(sistema: SistemaNumerico): Option[Rune] =
  let rs = sistema.separador.toRunes()
  if rs.len == 1: some(rs[0]) else: none(Rune)


proc transicionKeth(
  estado: EstadoAFDKeth,
  r: Rune,
  sep: Option[Rune]
): EstadoAFDKeth =
  let esSep = sep.isSome and r == sep.get()
  case estado
  of ekInicio:
    if esLetraMinusculaKeth(r): return ekPalabra
    return ekInvalido
  of ekPalabra:
    if esLetraMinusculaKeth(r): return ekPalabra
    if esSep: return ekGuion
    return ekInvalido
  of ekGuion:
    if esLetraMinusculaKeth(r): return ekCompuesto
    return ekInvalido
  of ekCompuesto:
    if esLetraMinusculaKeth(r): return ekCompuesto
    if esSep: return ekGuion
    return ekInvalido
  of ekInvalido:
    if not r.isWhiteSpace:
      return ekInvalido
    return ekInicio


proc buscarEnCategoriaKeth(
  val: ValidadorKethari,
  lexema: string,
  categoria: string
): Option[string] =
  for f in val.formas:
    if f.categoria == categoria and f.forma == lexema:
      return some(f.concepto)
  result = none(string)


proc analizarVerboKeth(
  val: ValidadorKethari,
  lexema: string
): tuple[ok: bool, raiz, concepto, tiempo: string, negado: bool] =
  let prefNeg = reglaKeth(val, "negacion.prefijo")
  let sufPas = reglaKeth(val, "tiempo.pasado.sufijo")
  let sufFut = reglaKeth(val, "tiempo.futuro.sufijo")

  # Probar combinaciones validas de [nu-]<raiz>[-ok|-ime] contra los verbos en SQLite.
  var candidatosNeg = @[(negado: false, cuerpo: lexema)]
  if prefNeg.len > 0 and lexema.startsWith(prefNeg) and lexema.len > prefNeg.len:
    candidatosNeg.add((negado: true, cuerpo: lexema[prefNeg.len .. ^1]))

  for cn in candidatosNeg:
    # 1. Presente (sin sufijo)
    let cPres = buscarEnCategoriaKeth(val, cn.cuerpo, "verbo")
    if cPres.isSome:
      return (true, cn.cuerpo, cPres.get(), "presente", cn.negado)

    # 2. Pasado (-ok)
    if sufPas.len > 0 and cn.cuerpo.endsWith(sufPas) and cn.cuerpo.len > sufPas.len:
      let raiz = cn.cuerpo[0 ..< cn.cuerpo.len - sufPas.len]
      let cPas = buscarEnCategoriaKeth(val, raiz, "verbo")
      if cPas.isSome:
        return (true, raiz, cPas.get(), "pasado", cn.negado)

    # 3. Futuro (-ime)
    if sufFut.len > 0 and cn.cuerpo.endsWith(sufFut) and cn.cuerpo.len > sufFut.len:
      let raiz = cn.cuerpo[0 ..< cn.cuerpo.len - sufFut.len]
      let cFut = buscarEnCategoriaKeth(val, raiz, "verbo")
      if cFut.isSome:
        return (true, raiz, cFut.get(), "futuro", cn.negado)

  result = (false, "", "", "", false)


proc clasificarTokenKeth(
  val: ValidadorKethari,
  lexema: string,
  inicio, fin: int,
  esCompuesto: bool
): TokenKethari =
  result = TokenKethari(
    tipo: tkKethDesconocido,
    lexema: lexema,
    raiz: lexema,
    concepto: "",
    esPlural: false,
    esNegado: false,
    tiempo: "",
    valorNumerico: none(int),
    inicio: inicio,
    fin: fin
  )

  # 1. Numeros en base 6 desde SQLite (simples o compuestos con separador '-').
  let numOpt = valorNumero(val.sistema, lexema)
  if numOpt.isSome:
    result.tipo = tkKethNumero
    result.valorNumerico = numOpt
    return

  if esCompuesto:
    result.tipo = tkKethInvalido
    return

  # 2. Particula final de pregunta desde SQLite (ka).
  let partPreg = reglaKeth(val, "pregunta.final")
  if partPreg.len > 0 and lexema == partPreg:
    result.tipo = tkKethParticulaPregunta
    return

  # 3. Interrogativos.
  let cInt = buscarEnCategoriaKeth(val, lexema, "interrogativo")
  if cInt.isSome:
    result.tipo = tkKethInterrogativo
    result.concepto = cInt.get()
    return

  # 4. Pronombres.
  let cPron = buscarEnCategoriaKeth(val, lexema, "pronombre")
  if cPron.isSome:
    result.tipo = tkKethPronombre
    result.concepto = cPron.get()
    return

  # 5. Sustantivos (singular exacto o raiz + sufijo plural -esh).
  let cSust = buscarEnCategoriaKeth(val, lexema, "sustantivo")
  if cSust.isSome:
    result.tipo = tkKethSustantivo
    result.concepto = cSust.get()
    result.esPlural = false
    return

  let sufPlural = reglaKeth(val, "plural.sufijo")
  if sufPlural.len > 0 and lexema.endsWith(sufPlural) and lexema.len > sufPlural.len:
    let raiz = lexema[0 ..< lexema.len - sufPlural.len]
    let cSustPl = buscarEnCategoriaKeth(val, raiz, "sustantivo")
    if cSustPl.isSome:
      result.tipo = tkKethSustantivo
      result.raiz = raiz
      result.concepto = cSustPl.get()
      result.esPlural = true
      return

  # 6. Verbos ([nu-]<verbo>[-ok|-ime]).
  let vInfo = analizarVerboKeth(val, lexema)
  if vInfo.ok:
    result.tipo = tkKethVerbo
    result.raiz = vInfo.raiz
    result.concepto = vInfo.concepto
    result.esNegado = vInfo.negado
    result.tiempo = vInfo.tiempo
    return


proc tokenizarKethari*(
  val: ValidadorKethari,
  texto: string
): seq[TokenKethari] =
  ## AFD lexico independiente escrito a mano para Kethari.
  ## Rechaza signos espanoles (¿ ?), mayusculas, digitos arabigos y simbolos ajenos.
  let runes = texto.toRunes()
  let sep = separadorRune(val.sistema)
  var i = 0

  while i < runes.len:
    if runes[i].isWhiteSpace:
      inc i
      continue

    let inicio = i
    var estado = transicionKeth(ekInicio, runes[i], sep)
    inc i

    while i < runes.len and not runes[i].isWhiteSpace:
      estado = transicionKeth(estado, runes[i], sep)
      inc i

    var lexema = ""
    for k in inicio ..< i:
      lexema.add($runes[k])

    case estado
    of ekPalabra:
      result.add(clasificarTokenKeth(val, lexema, inicio, i, false))
    of ekCompuesto:
      result.add(clasificarTokenKeth(val, lexema, inicio, i, true))
    else:
      result.add(TokenKethari(
        tipo: tkKethInvalido,
        lexema: lexema,
        raiz: "",
        concepto: "",
        valorNumerico: none(int),
        inicio: inicio,
        fin: i
      ))


# ---------------------------------------------------------------------------
# Analizador Sintactico Descendente Recursivo independiente para Kethari
# ---------------------------------------------------------------------------

proc fin(p: ParserKeth): bool =
  p.pos >= p.tokens.len

proc actual(p: ParserKeth): TokenKethari =
  p.tokens[p.pos]

proc avanzar(p: var ParserKeth) =
  if p.pos < p.tokens.len:
    inc p.pos

proc parseSintagmaNominalKeth(p: var ParserKeth): bool =
  ## <keth-sn> ::= [ <keth-numero> ] [ <keth-poseedor> ] <keth-sustantivo>
  let marca = p.pos
  var numeroOpt = none(int)

  if not p.fin and p.actual.tipo == tkKethNumero:
    numeroOpt = p.actual.valorNumerico
    p.avanzar()

  # Poseedor antes de lo poseido (regla poseedor.posicion = antes_poseido).
  if not p.fin and p.actual.tipo == tkKethPronombre:
    if p.pos + 1 < p.tokens.len and p.tokens[p.pos + 1].tipo == tkKethSustantivo:
      p.avanzar()

  if p.fin or p.actual.tipo != tkKethSustantivo:
    p.pos = marca
    return false

  let sust = p.actual
  # Validar regla obligatoria: en Kethari, plural -esh se exige siempre con numero > 1.
  let pluralConNum = reglaKeth(p.val, "plural.con_numero") == "1"
  if pluralConNum and numeroOpt.isSome and numeroOpt.get() > 1 and not sust.esPlural:
    p.errorMsg = "En Kethari el sustantivo '" & sust.lexema &
      "' con numero " & $numeroOpt.get() & " exige sufijo plural '-" &
      reglaKeth(p.val, "plural.sufijo") & "'"
    p.pos = marca
    return false

  p.avanzar()
  result = true

proc parseArgumentoKeth(p: var ParserKeth): bool =
  ## <keth-argumento> ::= <keth-sn> | <keth-pronombre>
  if p.parseSintagmaNominalKeth():
    return true
  if p.errorMsg.len > 0:
    return false
  if not p.fin and p.actual.tipo == tkKethPronombre:
    p.avanzar()
    return true
  result = false

proc parseVerboKeth(p: var ParserKeth): bool =
  ## <keth-verbo>
  if not p.fin and p.actual.tipo == tkKethVerbo:
    p.avanzar()
    p.tieneVerbo = true
    return true
  result = false

proc parseCuerpoSOV(p: var ParserKeth): bool =
  ## <keth-cuerpo-sov> ::= <sujeto> [ <objeto> ] <verbo>
  ##                     | [ <objeto> ] <verbo>  (solo cuando interrogativo es sujeto, ej. "sem")
  let marca = p.pos

  # Contar argumentos antes del verbo (maximo 2: sujeto y objeto).
  var args = 0
  while not p.fin and p.actual.tipo != tkKethVerbo and p.actual.tipo != tkKethParticulaPregunta:
    if not p.parseArgumentoKeth():
      if p.errorMsg.len == 0:
        p.errorMsg = "Token inesperado en posicion de argumento Kethari: '" & p.actual.lexema & "'"
      p.pos = marca
      return false
    inc args
    if args > 2:
      p.errorMsg = "Exceso de argumentos en clausula SOV Kethari"
      p.pos = marca
      return false

  if not p.parseVerboKeth():
    if p.errorMsg.len == 0:
      p.errorMsg = "Falta el verbo al final de la clausula SOV en Kethari"
    p.pos = marca
    return false

  let sujOblig = reglaKeth(p.val, "sujeto.obligatorio") == "1"
  if sujOblig and args == 0 and not p.interrogativoEsSujeto:
    p.errorMsg = "Falta sujeto obligatorio en Kethari"
    p.pos = marca
    return false

  if p.interrogativoEsSujeto:
    p.tieneSujeto = true
    if args == 1:
      p.tieneObjeto = true
    elif args > 1:
      p.errorMsg = "Demasiados argumentos en pregunta con sujeto interrogativo"
      p.pos = marca
      return false
  else:
    p.tieneSujeto = args >= 1
    p.tieneObjeto = args == 2

  result = true

proc parseOracionKeth(p: var ParserKeth): tuple[ok: bool, estructura: string] =
  ## <keth-oracion> ::= [ <keth-interrogativo> ] <keth-cuerpo-sov> [ <keth-ka> ]
  ##                  | <keth-sn>
  var contieneVerboOPregunta = false
  for tok in p.tokens:
    if tok.tipo in {tkKethVerbo, tkKethParticulaPregunta, tkKethInterrogativo}:
      contieneVerboOPregunta = true
      break

  # Frase nominal aislada (ej. "ul vael", "an hosk", "ra-sel kumesh") cuando no hay verbo ni marca interrogativa.
  if not contieneVerboOPregunta:
    if p.parseSintagmaNominalKeth() and p.fin:
      return (true, "frase_nominal")
    if p.errorMsg.len == 0:
      p.errorMsg = "Frase Kethari sin verbo ni estructura nominal valida (posiblemente orden de poseedor o argumentos invalido)"
    return (false, "")

  # Interrogativo opcional al inicio (segun regla interrogativo.posicion = inicio).
  if not p.fin and p.actual.tipo == tkKethInterrogativo:
    p.tieneInterrogativo = true
    if p.actual.concepto == "pregunta_quien":
      p.interrogativoEsSujeto = true
    p.avanzar()

  if p.parseCuerpoSOV():
    if not p.fin and p.actual.tipo == tkKethParticulaPregunta:
      p.esPregunta = true
      p.avanzar()

    if not p.fin:
      p.errorMsg = "Tokens sobrantes tras el cierre de la oracion Kethari: '" & p.actual.lexema & "'"
      return (false, "")

    if p.tieneInterrogativo and not p.esPregunta:
      p.errorMsg = "Pregunta Kethari con interrogativo sin particula final '" &
        reglaKeth(p.val, "pregunta.final") & "'"
      return (false, "")

    let tipoEst = if p.esPregunta: "pregunta_SOV" else: "afirmacion_SOV"
    return (true, tipoEst)

  result = (false, "")


proc validarKethari*(
  val: ValidadorKethari,
  texto: string
): ResultadoValidacion =
  result = ResultadoValidacion(
    valido: false,
    idioma: "kethari",
    motivo: "",
    tokens: @[],
    estructura: ""
  )

  let limpio = texto.strip()
  if limpio.len == 0:
    result.motivo = "Traduccion Kethari vacia"
    return

  result.tokens = tokenizarKethari(val, limpio)
  if result.tokens.len == 0:
    result.motivo = "Sin tokens validos en Kethari"
    return

  # Fase lexica: rechazar cualquier token invalido o no respaldado por SQLite.
  for tok in result.tokens:
    if tok.tipo == tkKethInvalido:
      result.motivo = "Token lexico invalido en Kethari (pos " & $tok.inicio & "): '" & tok.lexema & "'"
      return
    if tok.tipo == tkKethDesconocido:
      result.motivo = "Palabra Kethari no respaldada en la base de datos (pos " & $tok.inicio & "): '" & tok.lexema & "'"
      return

  # Fase sintactica descendente recursiva.
  var p = ParserKeth(
    val: val,
    tokens: result.tokens,
    pos: 0,
    errorMsg: "",
    tieneInterrogativo: false,
    interrogativoEsSujeto: false,
    tieneSujeto: false,
    tieneObjeto: false,
    tieneVerbo: false,
    esPregunta: false
  )

  let res = p.parseOracionKeth()
  if res.ok:
    result.valido = true
    result.estructura = res.estructura
  else:
    result.valido = false
    result.motivo =
      if p.errorMsg.len > 0: p.errorMsg
      else: "Estructura sintactica invalida en Kethari"
