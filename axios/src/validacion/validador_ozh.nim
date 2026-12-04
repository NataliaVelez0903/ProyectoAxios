import std/[options, strutils, unicode]
import db_connector/db_sqlite
import base_datos
import datos_destino

type
  TipoTokenOzh* = enum
    tkOzhTiempo
    tkOzhNegacion
    tkOzhVerbo
    tkOzhEvidencial
    tkOzhNumero
    tkOzhPronombre
    tkOzhSustantivo
    tkOzhInterrogativo
    tkOzhDesconocido
    tkOzhInvalido

  TokenOzh* = object
    tipo*: TipoTokenOzh
    lexema*: string
    raiz*: string
    concepto*: string
    esPreguntaPrefijo*: bool
    valorNumerico*: Option[int]
    inicio*: int
    fin*: int

  ValidadorOzh* = object
    formas*: seq[tuple[concepto, forma, estado, notas, categoria: string]]
    reglas*: seq[ReglaDestino]
    sistema*: SistemaNumerico

  ResultadoValidacionOzh* = object
    valido*: bool
    idioma*: string
    motivo*: string
    tokens*: seq[TokenOzh]
    estructura*: string

  EstadoAFDOzh = enum
    eoInicio
    eoPalabra
    eoGuion
    eoCompuesto
    eoInvalido

  ParserOzh = object
    val: ValidadorOzh
    tokens: seq[TokenOzh]
    pos: int
    errorMsg: string
    tieneTiempo: bool
    esNegada: bool
    esPreguntaPrefijo: bool
    tieneEvidencial: bool
    tieneInterrogativo: bool
    interrogativoConcepto: string


proc cargarValidadorOzh*(db: DbConn, versionId: string): ValidadorOzh =
  ValidadorOzh(
    formas: cargarFormasConCategoria(db, versionId, "ozh"),
    reglas: cargarReglasDestino(db, versionId, "ozh"),
    sistema: cargarSistemaNumerico(db, versionId, "ozh")
  )


proc reglaOzh(val: ValidadorOzh, clave: string): string =
  buscarRegla(val.reglas, clave)


proc esLetraOzh(r: Rune): bool =
  ## El alfabeto de Ozh incluye letras minusculas Unicode (incluyendo ü) y la pausa glotal ʔ (U+0294).
  if int(r) == 0x0294:
    return true
  r.isAlpha and r == r.toLower()


proc separadorRuneOzh(sistema: SistemaNumerico): Option[Rune] =
  let rs = sistema.separador.toRunes()
  if rs.len == 1: some(rs[0]) else: none(Rune)


proc transicionOzh(
  estado: EstadoAFDOzh,
  r: Rune,
  sep: Option[Rune]
): EstadoAFDOzh =
  let esSep = sep.isSome and r == sep.get()
  case estado
  of eoInicio:
    if esLetraOzh(r): return eoPalabra
    return eoInvalido
  of eoPalabra:
    if esLetraOzh(r): return eoPalabra
    if esSep: return eoGuion
    return eoInvalido
  of eoGuion:
    if esLetraOzh(r): return eoCompuesto
    return eoInvalido
  of eoCompuesto:
    if esLetraOzh(r): return eoCompuesto
    if esSep: return eoGuion
    return eoInvalido
  of eoInvalido:
    if not r.isWhiteSpace:
      return eoInvalido
    return eoInicio


proc buscarEnCategoriaOzh(
  val: ValidadorOzh,
  lexema: string,
  categoria: string
): Option[string] =
  for f in val.formas:
    if f.categoria == categoria and f.forma == lexema:
      return some(f.concepto)
  result = none(string)


proc clasificarTokenOzh(
  val: ValidadorOzh,
  lexema: string,
  inicio, fin: int,
  esCompuesto: bool
): TokenOzh =
  result = TokenOzh(
    tipo: tkOzhDesconocido,
    lexema: lexema,
    raiz: lexema,
    concepto: "",
    esPreguntaPrefijo: false,
    valorNumerico: none(int),
    inicio: inicio,
    fin: fin
  )

  # 1. Numeros en base 10 desde SQLite (simples o compuestos con '-').
  let numOpt = valorNumero(val.sistema, lexema)
  if numOpt.isSome:
    result.tipo = tkOzhNumero
    result.valorNumerico = numOpt
    return

  if esCompuesto:
    result.tipo = tkOzhInvalido
    return

  # 2. Marcadores de tiempo desde SQLite (ʔoka, venu).
  let mPas = reglaOzh(val, "tiempo.pasado.marcador")
  let mFut = reglaOzh(val, "tiempo.futuro.marcador")
  if (mPas.len > 0 and lexema == mPas) or (mFut.len > 0 and lexema == mFut):
    result.tipo = tkOzhTiempo
    return

  # 3. Palabra de negacion desde SQLite (ne).
  let neg = reglaOzh(val, "negacion.palabra")
  if neg.len > 0 and lexema == neg:
    result.tipo = tkOzhNegacion
    return

  # 4. Particulas evidenciales desde SQLite (zi, mar, tho).
  let evDir = reglaOzh(val, "evidencial.directo")
  let evRep = reglaOzh(val, "evidencial.reportado")
  let evInf = reglaOzh(val, "evidencial.inferido")
  if (evDir.len > 0 and lexema == evDir) or
     (evRep.len > 0 and lexema == evRep) or
     (evInf.len > 0 and lexema == evInf):
    result.tipo = tkOzhEvidencial
    return

  # 5. Interrogativos (wu, wem, wor, wak, wis).
  let cInt = buscarEnCategoriaOzh(val, lexema, "interrogativo")
  if cInt.isSome:
    result.tipo = tkOzhInterrogativo
    result.concepto = cInt.get()
    return

  # 6. Verbos (con o sin prefijo de pregunta ʔa- desde SQLite).
  let cVerbo = buscarEnCategoriaOzh(val, lexema, "verbo")
  if cVerbo.isSome:
    result.tipo = tkOzhVerbo
    result.concepto = cVerbo.get()
    result.esPreguntaPrefijo = false
    return

  let prefPreg = reglaOzh(val, "pregunta.prefijo")
  if prefPreg.len > 0 and lexema.startsWith(prefPreg) and lexema.len > prefPreg.len:
    let raiz = lexema[prefPreg.len .. ^1]
    let cVerboPreg = buscarEnCategoriaOzh(val, raiz, "verbo")
    if cVerboPreg.isSome:
      result.tipo = tkOzhVerbo
      result.raiz = raiz
      result.concepto = cVerboPreg.get()
      result.esPreguntaPrefijo = true
      return

  # 7. Pronombres.
  let cPron = buscarEnCategoriaOzh(val, lexema, "pronombre")
  if cPron.isSome:
    result.tipo = tkOzhPronombre
    result.concepto = cPron.get()
    return

  # 8. Sustantivos (en Ozh NO tienen plural: coincidencia exacta contra SQLite).
  let cSust = buscarEnCategoriaOzh(val, lexema, "sustantivo")
  if cSust.isSome:
    result.tipo = tkOzhSustantivo
    result.concepto = cSust.get()
    return


proc tokenizarOzh*(
  val: ValidadorOzh,
  texto: string
): seq[TokenOzh] =
  ## AFD lexico independiente escrito a mano para Ozh (con soporte Unicode para ʔ y ü).
  let runes = texto.toRunes()
  let sep = separadorRuneOzh(val.sistema)
  var i = 0

  while i < runes.len:
    if runes[i].isWhiteSpace:
      inc i
      continue

    let inicio = i
    var estado = transicionOzh(eoInicio, runes[i], sep)
    inc i

    while i < runes.len and not runes[i].isWhiteSpace:
      estado = transicionOzh(estado, runes[i], sep)
      inc i

    var lexema = ""
    for k in inicio ..< i:
      lexema.add($runes[k])

    case estado
    of eoPalabra:
      result.add(clasificarTokenOzh(val, lexema, inicio, i, false))
    of eoCompuesto:
      result.add(clasificarTokenOzh(val, lexema, inicio, i, true))
    else:
      result.add(TokenOzh(
        tipo: tkOzhInvalido,
        lexema: lexema,
        raiz: "",
        concepto: "",
        valorNumerico: none(int),
        inicio: inicio,
        fin: i
      ))


# ---------------------------------------------------------------------------
# Analizador Sintactico Descendente Recursivo independiente para Ozh
# ---------------------------------------------------------------------------

proc fin(p: ParserOzh): bool =
  p.pos >= p.tokens.len

proc actual(p: ParserOzh): TokenOzh =
  p.tokens[p.pos]

proc avanzar(p: var ParserOzh) =
  if p.pos < p.tokens.len:
    inc p.pos

proc parseSintagmaNominalOzh(p: var ParserOzh): bool =
  ## <ozh-sn> ::= [ <ozh-numero> ] <ozh-sustantivo> [ <ozh-poseedor> ]
  let marca = p.pos

  if not p.fin and p.actual.tipo == tkOzhNumero:
    p.avanzar()

  if p.fin or p.actual.tipo != tkOzhSustantivo:
    p.pos = marca
    return false

  p.avanzar()

  # Poseedor detras de lo poseido (regla poseedor.posicion = despues_poseido, ej. "thüm sha").
  # Si sigue un pronombre y ya estamos en el objeto o seguido por otro SN/interrogativo/fin,
  # el pronombre modifica al sustantivo como poseedor.
  if not p.fin and p.actual.tipo == tkOzhPronombre:
    p.avanzar()

  result = true

proc parseArgumentoOzh(p: var ParserOzh): bool =
  ## <ozh-argumento> ::= <ozh-pronombre> | <ozh-sn>
  if not p.fin and p.actual.tipo == tkOzhPronombre:
    p.avanzar()
    return true
  if p.parseSintagmaNominalOzh():
    return true
  result = false

proc parseClausulaVSO(p: var ParserOzh): bool =
  ## <ozh-clausula> ::= [ <tiempo> ] [ <negacion> ] <verbo> <evidencial> <argumentos> [ <interrogativo> ]
  let marca = p.pos

  # 1. Marcador temporal opcional al inicio (ʔoka / venu).
  if not p.fin and p.actual.tipo == tkOzhTiempo:
    p.tieneTiempo = true
    p.avanzar()

  # 2. Negacion opcional inmediatamente antes del verbo (ne).
  if not p.fin and p.actual.tipo == tkOzhNegacion:
    p.esNegada = true
    p.avanzar()

  # 3. Verbo obligatorio (invariable, con prefijo ʔa- en preguntas).
  if p.fin or p.actual.tipo != tkOzhVerbo:
    p.errorMsg = "En Ozh (orden VSO) se esperaba un verbo tras el tiempo/negacion"
    p.pos = marca
    return false

  p.esPreguntaPrefijo = p.actual.esPreguntaPrefijo
  p.avanzar()

  # 4. Particula evidencial OBLIGATORIA inmediatamente despues del verbo (zi / mar / tho).
  let evOblig = reglaOzh(p.val, "evidencial.obligatorio") == "1"
  if not p.fin and p.actual.tipo == tkOzhEvidencial:
    p.tieneEvidencial = true
    p.avanzar()
  elif evOblig:
    p.errorMsg = "Falta la particula evidencial obligatoria (zi, mar o tho) justo despues del verbo en Ozh"
    p.pos = marca
    return false

  # 5. Argumentos: sujeto obligatorio y objeto opcional.
  var args = 0
  while not p.fin and p.actual.tipo != tkOzhInterrogativo:
    if not p.parseArgumentoOzh():
      p.errorMsg = "Token inesperado en posicion de argumento Ozh: '" & p.actual.lexema & "'"
      p.pos = marca
      return false
    inc args
    if args > 2:
      p.errorMsg = "Exceso de argumentos en clausula VSO de Ozh"
      p.pos = marca
      return false

  # 6. Interrogativo opcional estrictamente al final (regla interrogativo.posicion = final).
  if not p.fin and p.actual.tipo == tkOzhInterrogativo:
    p.tieneInterrogativo = true
    p.interrogativoConcepto = p.actual.concepto
    p.avanzar()

  if not p.fin:
    p.errorMsg = "Tokens sobrantes tras el cierre de la oracion Ozh: '" & p.actual.lexema & "'"
    p.pos = marca
    return false

  # Coherencia de preguntas: interrogativo al final exige prefijo ʔa- en el verbo.
  if p.tieneInterrogativo and not p.esPreguntaPrefijo:
    p.errorMsg = "Pregunta Ozh con palabra interrogativa requiere prefijo verbal '" &
      reglaOzh(p.val, "pregunta.prefijo") & "-'"
    p.pos = marca
    return false

  # Sujeto obligatorio (salvo pregunta con wis actuando como sujeto interrogativo).
  let sujOblig = reglaOzh(p.val, "sujeto.obligatorio") == "1"
  let interrSujeto = p.tieneInterrogativo and p.interrogativoConcepto == "pregunta_quien"
  if sujOblig and args == 0 and not interrSujeto:
    p.errorMsg = "Falta sujeto obligatorio en Ozh"
    p.pos = marca
    return false

  result = true

proc parseOracionOzh(p: var ParserOzh): tuple[ok: bool, estructura: string] =
  let marca = p.pos

  # Si comienza con tiempo, negacion o verbo -> clausula VSO obligatoria.
  if not p.fin and p.actual.tipo in {tkOzhTiempo, tkOzhNegacion, tkOzhVerbo}:
    if p.parseClausulaVSO():
      let tipoEst = if p.esPreguntaPrefijo: "pregunta_VSO" else: "afirmacion_VSO"
      return (true, tipoEst)
    return (false, "")

  # Si comienza con numero o sustantivo -> frase nominal aislada (ej. "thüm sha").
  p.pos = marca
  if p.parseSintagmaNominalOzh() and p.fin:
    return (true, "frase_nominal")

  if p.errorMsg.len == 0:
    p.errorMsg = "Orden invalido en Ozh: una clausula debe iniciar con tiempo, negacion o verbo (VSO)"
  result = (false, "")


proc validarOzh*(
  val: ValidadorOzh,
  texto: string
): ResultadoValidacionOzh =
  result = ResultadoValidacionOzh(
    valido: false,
    idioma: "ozh",
    motivo: "",
    tokens: @[],
    estructura: ""
  )

  let limpio = texto.strip()
  if limpio.len == 0:
    result.motivo = "Traduccion Ozh vacia"
    return

  result.tokens = tokenizarOzh(val, limpio)
  if result.tokens.len == 0:
    result.motivo = "Sin tokens validos en Ozh"
    return

  # Fase lexica: rechazar tokens invalidos o no respaldados por SQLite.
  for tok in result.tokens:
    if tok.tipo == tkOzhInvalido:
      result.motivo = "Token lexico invalido en Ozh (pos " & $tok.inicio & "): '" & tok.lexema & "'"
      return
    if tok.tipo == tkOzhDesconocido:
      result.motivo = "Palabra Ozh no respaldada en la base de datos (pos " & $tok.inicio & "): '" & tok.lexema & "'"
      return

  # Fase sintactica descendente recursiva.
  var p = ParserOzh(
    val: val,
    tokens: result.tokens,
    pos: 0,
    errorMsg: "",
    tieneTiempo: false,
    esNegada: false,
    esPreguntaPrefijo: false,
    tieneEvidencial: false,
    tieneInterrogativo: false,
    interrogativoConcepto: ""
  )

  let res = p.parseOracionOzh()
  if res.ok:
    result.valido = true
    result.estructura = res.estructura
  else:
    result.valido = false
    result.motivo =
      if p.errorMsg.len > 0: p.errorMsg
      else: "Estructura sintactica invalida en Ozh"
