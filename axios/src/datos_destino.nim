import std/[options, strutils]
import db_connector/db_sqlite

type
  ReglaDestino* = tuple[clave, valor, estado: string]
  FormaLexica* = tuple[concepto, forma, estado, notas: string]
  DigitoForma* = tuple[valor: int, forma: string]
  SistemaNumerico* = object
    base*: int
    separador*: string
    digitos*: seq[DigitoForma]

  GeneradorDestino* = object
    idioma*: string
    reglas*: seq[ReglaDestino]
    formas*: seq[FormaLexica]
    sistema*: SistemaNumerico

proc cargarReglasDestino*(db: DbConn, versionId, idioma: string): seq[ReglaDestino] =
  for fila in db.getAllRows(sql"""
    SELECT clave, valor, estado
    FROM reglas
    WHERE version_id = ? AND idioma = ? AND estado = 'documentada'
    ORDER BY clave
  """, versionId, idioma):
    result.add((clave: fila[0], valor: fila[1], estado: fila[2]))

proc cargarFormasLexicas*(db: DbConn, versionId, idioma: string): seq[FormaLexica] =
  for fila in db.getAllRows(sql"""
    SELECT c.clave, e.forma, e.estado, e.notas
    FROM entradas_lexicas AS e
    JOIN conceptos AS c ON c.id = e.concepto_id
    WHERE e.version_id = ? AND e.idioma = ?
    ORDER BY c.clave, e.forma
  """, versionId, idioma):
    result.add((concepto: fila[0], forma: fila[1], estado: fila[2], notas: fila[3]))

proc cargarSistemaNumerico*(db: DbConn, versionId, idioma: string): SistemaNumerico =
  let sistemas = db.getAllRows(sql"""
    SELECT id, base, separador
    FROM sistemas_numeracion
    WHERE version_id = ? AND idioma = ?
  """, versionId, idioma)

  if sistemas.len == 0:
    raise newException(ValueError, "No hay sistema numerico para: " & idioma)

  result.base = parseInt(sistemas[0][1])
  result.separador = sistemas[0][2]

  for fila in db.getAllRows(sql"""
    SELECT valor, forma
    FROM digitos
    WHERE sistema_id = ?
    ORDER BY valor
  """, sistemas[0][0]):
    result.digitos.add((valor: parseInt(fila[0]), forma: fila[1]))

proc buscarRegla*(reglas: openArray[ReglaDestino], clave: string): string =
  for regla in reglas:
    if regla.clave == clave:
      return regla.valor
  result = ""

proc conceptoDeForma*(formas: openArray[FormaLexica], forma: string): string =
  for entrada in formas:
    if entrada.forma == forma:
      return entrada.concepto
  result = ""

proc formasDeConcepto*(formas: openArray[FormaLexica], concepto: string): seq[string] =
  for entrada in formas:
    if entrada.concepto == concepto and entrada.forma notin result:
      result.add(entrada.forma)

proc formaDeConcepto*(formas: openArray[FormaLexica], concepto: string, indice: int = 0): string =
  let candidatas = formasDeConcepto(formas, concepto)
  if candidatas.len == 0:
    raise newException(ValueError, "No hay forma lexica para: " & concepto)
  let pos = if indice < candidatas.len: indice else: 0
  result = candidatas[pos]

proc formaExacta*(formas: openArray[FormaLexica], concepto, preferida: string): string =
  for entrada in formas:
    if entrada.concepto == concepto and entrada.forma == preferida:
      return preferida
  result = ""

proc estadoDeForma*(formas: openArray[FormaLexica], concepto, forma: string): string =
  for entrada in formas:
    if entrada.concepto == concepto and entrada.forma == forma:
      return entrada.estado
  result = ""

proc formaDigito*(sistema: SistemaNumerico, valor: int): string =
  for digito in sistema.digitos:
    if digito.valor == valor:
      return digito.forma
  raise newException(ValueError, "No hay digito para el valor: " & $valor)

proc valorDigito*(sistema: SistemaNumerico, forma: string): int =
  for digito in sistema.digitos:
    if digito.forma == forma:
      return digito.valor
  raise newException(ValueError, "No hay digito para la forma: " & forma)

proc formatearNumero*(sistema: SistemaNumerico, valor: int): string =
  if valor < 0:
    raise newException(ValueError, "La cantidad no puede ser negativa")

  if valor == 0:
    return formaDigito(sistema, 0)

  var resto = valor
  var piezas: seq[string] = @[]

  while resto > 0:
    piezas.add(formaDigito(sistema, resto mod sistema.base))
    resto = resto div sistema.base

  var invertidas: seq[string] = @[]
  for i in countdown(piezas.len - 1, 0):
    invertidas.add(piezas[i])

  result = invertidas.join(sistema.separador)

proc cargarGenerador*(db: DbConn, versionId, idioma: string): GeneradorDestino =
  GeneradorDestino(
    idioma: idioma,
    reglas: cargarReglasDestino(db, versionId, idioma),
    formas: cargarFormasLexicas(db, versionId, idioma),
    sistema: cargarSistemaNumerico(db, versionId, idioma)
  )

proc buscarReglasPorPrefijo*(
  reglas: openArray[ReglaDestino],
  prefijo: string
): seq[ReglaDestino] =
  for regla in reglas:
    if regla.clave.startsWith(prefijo):
      result.add(regla)

proc valorNumero*(sistema: SistemaNumerico, texto: string): Option[int] =
  let limpio = texto.strip()
  if limpio.len == 0:
    return none(int)

  let piezas =
    if sistema.separador.len > 0:
      limpio.split(sistema.separador)
    else:
      @[limpio]

  if piezas.len == 0:
    return none(int)

  var total = 0
  for pieza in piezas:
    if pieza.len == 0:
      return none(int)
    var encontrado = false
    for digito in sistema.digitos:
      if digito.forma == pieza:
        total = total * sistema.base + digito.valor
        encontrado = true
        break
    if not encontrado:
      return none(int)

  result = some(total)
