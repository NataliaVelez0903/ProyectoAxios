import std/[strutils, unicode]
import normalizador

type
  InterpretacionVerbal* = object
    forma*: string
    infinitivo*: string
    raiz*: string
    terminacion*: string
    persona*: int
    numero*: string
    tiempo*: string
    coincidenciaExacta*: bool


proc listarExplicitas(
  reglas: openArray[tuple[clave, valor: string]]
): seq[string] =
  for regla in reglas:
    let partes = regla.clave.split('.')
    if partes.len == 4 and
       partes[0] == "morfologia" and
       partes[1] == "lexema" and
       partes[2] == "explicita":
      if partes[3] notin result:
        result.add(partes[3])


proc seleccionarVerbosRegulares*(
  verbosDiccionario: openArray[string],
  reglas: openArray[tuple[clave, valor: string]]
): seq[string] =
  ## Selecciona verbos regulares a partir de SQLite (sin listas quemadas):
  ## incluye los marcados como regulares en reglas y cualquier verbo del
  ## diccionario que no tenga conjugacion explicita/irregular.
  let explicitas = listarExplicitas(reglas)

  for regla in reglas:
    let partes = regla.clave.split('.')
    if partes.len == 4 and
       partes[0] == "morfologia" and
       partes[1] == "lexema" and
       partes[2] == "regular":
      if partes[3] notin result:
        result.add(partes[3])

  for verbo in verbosDiccionario:
    let limpio = normalizarBasico(verbo)
    if limpio.len <= 2:
      continue
    if limpio in explicitas:
      continue
    if limpio notin result:
      result.add(limpio)


proc aplicarAjusteOrtografico(
  verbo: string,
  raiz: string,
  tiempo: string,
  persona: int,
  numero: string,
  terminacion: string,
  reglas: openArray[tuple[clave, valor: string]]
): string =
  ## Aplica ajustes ortograficos definidos en SQLite (morfologia.ajuste.* y
  ## morfologia.ajuste_reemplazo.*), sin quemar reglas en codigo.
  for regla in reglas:
    let partes = regla.clave.split('.')
    if partes.len != 6 or partes[0] != "morfologia":
      continue

    let sufijoInf = partes[2]
    let reglaTiempo = partes[3]
    let reglaPersona = parseInt(partes[4])
    let reglaNumero = partes[5]

    if not verbo.endsWith(sufijoInf):
      continue
    if reglaTiempo != tiempo or reglaPersona != persona or reglaNumero != numero:
      continue

    if partes[1] == "ajuste":
      return raiz & regla.valor & terminacion

    if partes[1] == "ajuste_reemplazo":
      let runes = raiz.toRunes()
      if runes.len > 0:
        var nuevaRaiz = ""
        for i in 0 ..< (runes.len - 1):
          nuevaRaiz.add($runes[i])
        return nuevaRaiz & regla.valor & terminacion

  result = raiz & terminacion


proc generarFormasRegulares*(
  verbos: openArray[string],
  reglas: openArray[tuple[clave, valor: string]]
): seq[InterpretacionVerbal] =

  # Recoger los grupos de conjugacion regulares definidos en SQLite.
  var gruposConocidos: seq[string] = @[]
  for regla in reglas:
    let partes = regla.clave.split('.')
    if partes.len == 6 and partes[0] == "morfologia" and partes[1] == "regular":
      if partes[2] notin gruposConocidos:
        gruposConocidos.add(partes[2])

  for verbo in verbos:
    if verbo.len <= 2:
      continue

    var grupo = ""
    for candidato in gruposConocidos:
      if verbo.endsWith(candidato) and verbo.len > candidato.len:
        grupo = candidato
        break

    if grupo.len == 0:
      continue

    let raiz = verbo[0 ..< verbo.len - grupo.len]

    # Agregamos el infinitivo.
    result.add(InterpretacionVerbal(
      forma: verbo,
      infinitivo: verbo,
      raiz: raiz,
      terminacion: grupo,
      persona: 0,
      numero: "no_aplica",
      tiempo: "infinitivo"
    ))

    # Generamos las conjugaciones desde las reglas de SQLite.
    for regla in reglas:
      let partes = regla.clave.split('.')

      if partes.len != 6:
        continue

      if partes[0] != "morfologia" or
         partes[1] != "regular" or
         partes[2] != grupo:
        continue

      let tiempo = partes[3]
      let persona = parseInt(partes[4])
      let numero = partes[5]
      let terminacion = regla.valor

      let forma = aplicarAjusteOrtografico(
        verbo,
        raiz,
        tiempo,
        persona,
        numero,
        terminacion,
        reglas
      )

      result.add(InterpretacionVerbal(
        forma: forma,
        infinitivo: verbo,
        raiz: raiz,
        terminacion: terminacion,
        persona: persona,
        numero: numero,
        tiempo: tiempo
      ))


proc analizarVerbo*(
  palabra: string,
  formasVerbales: openArray[InterpretacionVerbal],
  reglasNormalizacion: openArray[tuple[clave, valor: string]]
): seq[InterpretacionVerbal] =

  let entrada = normalizarBasico(palabra)

  let claveEntrada = crearClaveBusqueda(
    entrada,
    reglasNormalizacion
  )

  for forma in formasVerbales:
    let claveForma = crearClaveBusqueda(
      forma.forma,
      reglasNormalizacion
    )

    let exacta = entrada == forma.forma

    # Si la entrada tiene tilde, respetamos esa escritura.
    # Si no tiene tilde, conservamos posibles interpretaciones.
    if exacta or (
      entrada == claveEntrada and
      claveEntrada == claveForma
    ):
      var interpretacion = forma
      interpretacion.coincidenciaExacta = exacta
      result.add(interpretacion)


proc generarFormasExplicitas*(
  reglas: openArray[tuple[clave, valor: string]]
): seq[InterpretacionVerbal] =

  for reglaLexema in reglas:
    let partesLexema = reglaLexema.clave.split('.')

    if partesLexema.len != 4:
      continue

    if partesLexema[0] != "morfologia" or
       partesLexema[1] != "lexema" or
       partesLexema[2] != "explicita":
      continue

    let infinitivo = partesLexema[3]
    let raiz = reglaLexema.valor

    # Agregar el infinitivo.
    result.add(InterpretacionVerbal(
      forma: infinitivo,
      infinitivo: infinitivo,
      raiz: raiz,
      terminacion: "",
      persona: 0,
      numero: "no_aplica",
      tiempo: "infinitivo"
    ))

    # Consultar las conjugaciones explicitas.
    for regla in reglas:
      let partes = regla.clave.split('.')

      if partes.len != 6:
        continue

      if partes[0] != "morfologia" or
         partes[1] != "irregular" or
         partes[2] != infinitivo:
        continue

      result.add(InterpretacionVerbal(
        forma: regla.valor,
        infinitivo: infinitivo,
        raiz: raiz,
        terminacion: "",
        persona: parseInt(partes[4]),
        numero: partes[5],
        tiempo: partes[3]
      ))


proc generarFormasVerbales*(
  reglas: openArray[tuple[clave, valor: string]],
  verbosDiccionario: openArray[string] = @[]
): seq[InterpretacionVerbal] =
  let regulares = seleccionarVerbosRegulares(verbosDiccionario, reglas)

  result = generarFormasRegulares(
    regulares,
    reglas
  )

  let explicitas = generarFormasExplicitas(reglas)
  for forma in explicitas:
    result.add(forma)
