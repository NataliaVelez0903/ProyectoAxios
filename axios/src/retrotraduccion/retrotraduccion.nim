import std/[os, options, strutils, unicode]
import db_connector/db_sqlite
import base_datos
import datos_destino
import morfologia
import validador_kethari
import validador_ozh

type
  ResultadoRetro* = object
    valido*: bool
    motivo*: string
    estructura*: string
    glosas*: seq[string]
    lecturas*: seq[string]
    oraciones*: seq[string]
    advertencias*: seq[string]

proc equivalentesEs*(formas: openArray[FormaLexica], concepto: string): string =
  var alternativas: seq[string] = @[]
  for forma in formas:
    if forma.concepto == concepto and forma.estado in ["documentado", "corregido", "distincion_pendiente"] and
       forma.forma notin alternativas:
      alternativas.add(forma.forma)
  if alternativas.len == 0:
    return "[sin equivalente documentado: " & concepto & "]"
  result = alternativas.join(" / ")

type
  UnidadRetro = object
    clase: string
    texto: string

proc grupoNominal(unidades: openArray[UnidadRetro],
                  poseedorAntes: bool): string =
  if unidades.len == 0: return ""
  if unidades.len == 1 and unidades[0].clase == "pronombre":
    return unidades[0].texto

  var i = 0
  var cantidad, poseedor, sustantivo: string
  if unidades[i].clase == "numero":
    cantidad = unidades[i].texto
    inc i
  if poseedorAntes and i < unidades.len and unidades[i].clase == "pronombre":
    poseedor = unidades[i].texto
    inc i
  if i >= unidades.len or unidades[i].clase != "sustantivo": return ""
  sustantivo = unidades[i].texto
  inc i
  if not poseedorAntes and i < unidades.len and unidades[i].clase == "pronombre":
    poseedor = unidades[i].texto
    inc i
  if i != unidades.len: return ""
  result = sustantivo
  if cantidad.len > 0: result = cantidad & " " & result
  if poseedor.len > 0: result.add(" [poseedor: " & poseedor & "]")

proc agregarLectura(lecturas: var seq[string], sujeto, verbo, objeto,
                    interrogativo: string) =
  var lectura = "Sujeto: " & sujeto & " | Verbo: " & verbo
  if objeto.len > 0: lectura.add(" | Objeto: " & objeto)
  if interrogativo.len > 0: lectura.add(" | Interrogativo: " & interrogativo)
  if lectura notin lecturas: lecturas.add(lectura)

proc reconstruir(unidades: seq[UnidadRetro], verbo, interrogativo,
                  conceptoInterrogativo: string, poseedorAntes: bool): seq[string] =
  let grupo = grupoNominal(unidades, poseedorAntes)
  if verbo.len == 0:
    if grupo.len > 0: result.add("Frase nominal: " & grupo)
    return

  # Quien puede representar el sujeto o el objeto. No adivinar su rol.
  if conceptoInterrogativo == "pregunta_quien":
    if unidades.len == 0 or grupo.len > 0:
      agregarLectura(result, interrogativo, verbo, grupo, interrogativo)
    if grupo.len > 0:
      agregarLectura(result, grupo, verbo, interrogativo, interrogativo)
    return

  # Una sola entidad puede ser el sujeto de una clausula sin objeto.
  if grupo.len > 0:
    agregarLectura(result, grupo, verbo, "", interrogativo)

  # Probar todas las divisiones posibles entre sujeto y objeto.
  for corte in 1 ..< unidades.len:
    let sujeto = grupoNominal(unidades[0 ..< corte], poseedorAntes)
    let objeto = grupoNominal(unidades[corte .. ^1], poseedorAntes)
    if sujeto.len > 0 and objeto.len > 0:
      agregarLectura(result, sujeto, verbo, objeto, interrogativo)


# Reconstruccion de frases a partir de las lecturas del analizador.
# Se preservan las glosas cuando no hay informacion suficiente.
type
  GrupoEs = object
    texto: string
    persona: int
    numero: string
    pronombre: bool

proc reglaRetro(reglas: openArray[tuple[clave, valor: string]],
                clave: string): string =
  for regla in reglas:
    if regla.clave == clave:
      return regla.valor
  result = ""

proc pluralEs(palabra: string,
              reglas: openArray[tuple[clave, valor: string]]): string =
  if palabra.len == 0: return ""
  const prefijo = "sintaxis.plural.regla."
  var terminacion, sufijo: string

  # Aplicar primero la sustitucion mas especifica documentada en SQLite.
  for regla in reglas:
    if regla.clave.startsWith(prefijo) and
       regla.clave.len > prefijo.len and
       regla.valor.len > terminacion.len and
       palabra.endsWith(regla.valor):
      terminacion = regla.valor
      sufijo = regla.clave[prefijo.len .. ^1]
  if terminacion.len > 0:
    return palabra[0 ..< palabra.len - terminacion.len] & sufijo

  # Las clases de terminacion y la seleccion de sufijos son datos.
  let vocales = reglaRetro(reglas, "sintaxis.retro.plural.vocales")
  if vocales.len == 0: return ""
  let ultima = palabra.toRunes()[^1]
  let clase = if ultima in vocales.toRunes(): "vocal" else: "consonante"
  let clave = reglaRetro(reglas, "sintaxis.retro.plural." & clase)
  if not clave.startsWith(prefijo) or clave.len <= prefijo.len:
    return ""
  for regla in reglas:
    if regla.clave == clave and regla.valor.len == 0:
      return palabra & clave[prefijo.len .. ^1]
  result = ""

proc rasgosValidos(valor: string): bool =
  let partes = strutils.split(valor, '|')
  if partes.len != 2 or partes[1] notin ["singular", "plural"]:
    return false
  try:
    return parseInt(partes[0]) in 1..3
  except ValueError:
    return false

proc capitalizarEs(texto: string): string =
  let caracteres = texto.toRunes()
  if caracteres.len == 0: return ""
  result = $unicode.toUpper(caracteres[0])
  for i in 1 ..< caracteres.len:
    result.add($caracteres[i])

proc gruposEs(texto: string, formas: openArray[FormaLexica],
              reglas: openArray[tuple[clave, valor: string]]): seq[GrupoEs] =
  if texto.len == 0 or "[poseedor:" in texto or "[sin equivalente" in texto:
    return
  var limpio = texto.replace(" [inclusivo]", "").replace(" [exclusivo]", "")
  var plural = " [plural]" in limpio
  limpio = limpio.replace(" [plural]", "")
  let personaNominal = reglaRetro(reglas, "sintaxis.retro.nominal.persona")
  let cantidadSingular = reglaRetro(reglas, "sintaxis.retro.cantidad.singular")
  if personaNominal.len == 0 or cantidadSingular.len == 0:
    return
  var persona, singular: int
  try:
    persona = parseInt(personaNominal)
    singular = parseInt(cantidadSingular)
  except ValueError:
    return
  if persona notin 1..3 or singular < 0: return
  var cantidad = ""
  let espacio = limpio.find(' ')
  if espacio > 0:
    let prefijo = limpio[0 ..< espacio]
    try:
      let n = parseInt(prefijo)
      cantidad = prefijo & " "
      plural = n != singular or plural
      limpio = limpio[espacio + 1 .. ^1]
    except ValueError:
      discard
  for alternativa in strutils.split(limpio, " / "):
    var g = GrupoEs(texto: alternativa, persona: persona,
                    numero: (if plural: "plural" else: "singular"))
    for forma in formas:
      if forma.forma != alternativa: continue
      for regla in reglas:
        if regla.clave != "sintaxis.pronombre." & forma.concepto: continue
        if rasgosValidos(regla.valor):
          let rasgos = strutils.split(regla.valor, '|')
          g.persona = parseInt(rasgos[0])
          g.numero = rasgos[1]
          g.pronombre = true
    # Excepciones por forma superficial, no por palabras escritas en Nim.
    if g.pronombre:
      let ajuste = reglaRetro(reglas, "sintaxis.retro.concordancia." & alternativa)
      if ajuste.len > 0:
        if not rasgosValidos(ajuste): continue
        let rasgos = strutils.split(ajuste, '|')
        g.persona = parseInt(rasgos[0])
        g.numero = rasgos[1]
    if not g.pronombre and plural:
      g.texto = pluralEs(alternativa, reglas)
    if g.texto.len > 0:
      g.texto = cantidad & g.texto
      result.add(g)

proc agregarOracionesEs(lecturas: openArray[string],
                        formas: openArray[FormaLexica],
                        reglas: openArray[tuple[clave, valor: string]],
                        conjugaciones: openArray[InterpretacionVerbal],
                        pregunta: bool): seq[string] =
  for lectura in lecturas:
    if not lectura.startsWith("Sujeto: "): continue
    var sujeto, verbo, objeto, interrogativo: string
    for parte in strutils.split(lectura, " | "):
      if parte.startsWith("Sujeto: "): sujeto = parte[8 .. ^1]
      elif parte.startsWith("Verbo: "): verbo = parte[7 .. ^1]
      elif parte.startsWith("Objeto: "): objeto = parte[8 .. ^1]
      elif parte.startsWith("Interrogativo: "): interrogativo = parte[15 .. ^1]
    # No fabricar cliticos, posesivos ni roles interrogativos ambiguos.
    if interrogativo.len > 0: continue
    let negado = verbo.startsWith("no ")
    if negado: verbo = verbo[3 .. ^1]
    let marca = verbo.rfind(" [")
    if marca < 0 or not verbo.endsWith("]"): continue
    let tiempo = verbo[marca + 2 ..< verbo.len - 1]
    let infinitivos = strutils.split(verbo[0 ..< marca], " / ")
    let equivalenciaTiempo = reglaRetro(reglas, "sintaxis.retro.tiempo." & tiempo)
    let tiempos = if equivalenciaTiempo.len > 0:
                    strutils.split(equivalenciaTiempo, '|')
                  else: @[tiempo]
    let sujetos = gruposEs(sujeto, formas, reglas)
    var objetos = @[GrupoEs()]
    if objeto.len > 0: objetos = gruposEs(objeto, formas, reglas)
    for s in sujetos:
      for o in objetos:
        if o.pronombre: continue
        for f in conjugaciones:
          if f.infinitivo notin infinitivos or f.persona != s.persona or
             f.numero != s.numero: continue
          if f.tiempo notin tiempos: continue
          var frase = s.texto & " "
          if negado: frase.add("no ")
          frase.add(f.forma)
          if o.texto.len > 0: frase.add(" " & o.texto)
          frase = capitalizarEs(frase)
          if pregunta: frase = "¿" & frase & "?"
          else: frase.add(".")
          if frase notin result: result.add(frase)

proc completarOraciones(
  db: DbConn,
  versionId: string,
  formas: openArray[FormaLexica],
  pregunta: bool,
  retro: var ResultadoRetro
) =

  var reglas = cargarReglasSintaxis(db, versionId)

  let version = obtenerVersionConFecha(db, versionId)

  # Compatibilidad con versiones historicas.
  # No modifica el conocimiento almacenado en SQLite.
  if version.nombre in ["motor-1", "motor-2"]:

    let reglasHistoricas = @[
      (
        clave: "sintaxis.retro.plural.vocales",
        valor: "aeiou"
      ),
      (
        clave: "sintaxis.retro.plural.vocal",
        valor: "sintaxis.plural.regla.s"
      ),
      (
        clave: "sintaxis.retro.plural.consonante",
        valor: "sintaxis.plural.regla.es"
      ),
      (
        clave: "sintaxis.retro.nominal.persona",
        valor: "3"
      ),
      (
        clave: "sintaxis.retro.cantidad.singular",
        valor: "1"
      ),
      (
        clave: "sintaxis.retro.concordancia.usted",
        valor: "3|singular"
      ),
      (
        clave: "sintaxis.retro.tiempo.pasado",
        valor: "preterito|imperfecto"
      )
    ]

    for regla in reglasHistoricas:

      if reglaRetro(reglas, regla.clave).len == 0:
        reglas.add(regla)

  # Verificar que la politica este completa.
  for clave in [
    "sintaxis.retro.plural.vocales",
    "sintaxis.retro.plural.vocal",
    "sintaxis.retro.plural.consonante",
    "sintaxis.retro.nominal.persona",
    "sintaxis.retro.cantidad.singular",
    "sintaxis.retro.tiempo.pasado"
  ]:

    if reglaRetro(reglas, clave).len == 0:

      retro.advertencias.add(
        "Version sin politica completa de retrotraduccion: " &
        clave &
        ". Se conservan glosas y lecturas."
      )

      return

  let conjugaciones = generarFormasVerbales(
    cargarReglasMorfologicas(db, versionId),
    cargarVerbosEspanol(db, versionId)
  )

  retro.oraciones = agregarOracionesEs(
    retro.lecturas,
    formas,
    reglas,
    conjugaciones,
    pregunta
  )

  if retro.oraciones.len == 0:

    retro.advertencias.add(
      "No hay frase conjugada segura; consulte las lecturas y glosas."
    )

  else:

    retro.advertencias.add(
      "Frases orientativas: el original exacto puede no ser recuperable."
    )
proc retroKethari*(db: DbConn, versionId, texto: string): ResultadoRetro =
  let val = cargarValidadorKethari(db, versionId)
  let analisis = validarKethari(val, texto)
  if not analisis.valido:
    result.motivo = analisis.motivo
    return
  let formas = cargarFormasLexicas(db, versionId, "es")
  result.estructura = analisis.estructura
  for token in analisis.tokens:
    var glosa = ""
    case token.tipo
    of tkKethNumero:
      if token.valorNumerico.isNone:
        result.motivo = "Numero no reconocido"
        return
      glosa = $token.valorNumerico.get()
    of tkKethPronombre, tkKethSustantivo, tkKethInterrogativo, tkKethVerbo:
      glosa = equivalentesEs(formas, token.concepto)
      if token.tipo == tkKethSustantivo and token.esPlural:
        glosa.add(" [plural]")
      if token.tipo == tkKethVerbo:
        glosa.add(" [" & token.tiempo & "]")
        if token.esNegado: glosa.add(" [negacion]")
      if token.tipo == tkKethPronombre:
        for clus in ["inclusivo", "exclusivo"]:
          if token.lexema == buscarRegla(val.reglas, "pronombre." & token.concepto & "." & clus):
            glosa.add(" [" & clus & "]")
    of tkKethParticulaPregunta:
      glosa = "[pregunta]"
    else:
      result.motivo = "Token no reconocido: " & token.lexema
      return
    result.glosas.add(token.lexema & " -> " & glosa)
  var unidades: seq[UnidadRetro] = @[]
  var verbo, interrogativo, conceptoInterrogativo: string
  for token in analisis.tokens:
    case token.tipo
    of tkKethNumero:
      unidades.add(UnidadRetro(clase: "numero", texto: $token.valorNumerico.get()))
    of tkKethPronombre, tkKethSustantivo:
      var textoEs = equivalentesEs(formas, token.concepto)
      if token.tipo == tkKethSustantivo and token.esPlural:
        textoEs.add(" [plural]")
      if token.tipo == tkKethPronombre:
        for clus in ["inclusivo", "exclusivo"]:
          if token.lexema == buscarRegla(val.reglas, "pronombre." & token.concepto & "." & clus):
            textoEs.add(" [" & clus & "]")
      let clase = if token.tipo == tkKethPronombre: "pronombre" else: "sustantivo"
      unidades.add(UnidadRetro(clase: clase, texto: textoEs))
    of tkKethVerbo:
      verbo = equivalentesEs(formas, token.concepto) & " [" & token.tiempo & "]"
      if token.esNegado: verbo = "no " & verbo
    of tkKethInterrogativo:
      interrogativo = equivalentesEs(formas, token.concepto)
      conceptoInterrogativo = token.concepto
    else: discard
  result.lecturas = reconstruir(unidades, verbo, interrogativo, conceptoInterrogativo,
    buscarRegla(val.reglas, "poseedor.posicion") == "antes_poseido")
  if result.lecturas.len > 1:
    result.advertencias.add("Hay varias interpretaciones sintacticas posibles.")
  if result.lecturas.len == 0:
    result.advertencias.add("No se pudo reconstruir la estructura; se conservan las glosas.")
  var pregunta = false
  for token in analisis.tokens:
    if token.tipo == tkKethParticulaPregunta: pregunta = true
  completarOraciones(db, versionId, formas, pregunta, result)
  result.valido = true

proc retroOzh*(db: DbConn, versionId, texto: string): ResultadoRetro =
  let val = cargarValidadorOzh(db, versionId)
  let analisis = validarOzh(val, texto)
  if not analisis.valido:
    result.motivo = analisis.motivo
    return
  let formas = cargarFormasLexicas(db, versionId, "es")
  result.estructura = analisis.estructura
  for token in analisis.tokens:
    var glosa = ""
    case token.tipo
    of tkOzhNumero:
      if token.valorNumerico.isNone:
        result.motivo = "Numero no reconocido"
        return
      glosa = $token.valorNumerico.get()
    of tkOzhPronombre, tkOzhSustantivo, tkOzhInterrogativo, tkOzhVerbo:
      glosa = equivalentesEs(formas, token.concepto)
      if token.tipo == tkOzhVerbo and token.esPreguntaPrefijo:
        glosa.add(" [pregunta]")
    of tkOzhTiempo:
      if token.lexema == buscarRegla(val.reglas, "tiempo.pasado.marcador"):
        glosa = "[pasado]"
      elif token.lexema == buscarRegla(val.reglas, "tiempo.futuro.marcador"):
        glosa = "[futuro]"
    of tkOzhNegacion:
      glosa = "no"
    of tkOzhEvidencial:
      for evidencia in ["directo", "reportado", "inferido"]:
        if token.lexema == buscarRegla(val.reglas, "evidencial." & evidencia):
          glosa = "[evidencial: " & evidencia & "]"
          break
    else:
      discard
    if glosa.len == 0:
      result.motivo = "Token sin interpretacion: " & token.lexema
      return
    result.glosas.add(token.lexema & " -> " & glosa)
  var unidades: seq[UnidadRetro] = @[]
  var verbo, interrogativo, conceptoInterrogativo: string
  var tiempo = "presente"
  var negado = false
  for token in analisis.tokens:
    case token.tipo
    of tkOzhNumero:
      unidades.add(UnidadRetro(clase: "numero", texto: $token.valorNumerico.get()))
    of tkOzhPronombre, tkOzhSustantivo:
      let clase = if token.tipo == tkOzhPronombre: "pronombre" else: "sustantivo"
      unidades.add(UnidadRetro(clase: clase, texto: equivalentesEs(formas, token.concepto)))
    of tkOzhVerbo:
      verbo = equivalentesEs(formas, token.concepto)
    of tkOzhTiempo:
      if token.lexema == buscarRegla(val.reglas, "tiempo.pasado.marcador"):
        tiempo = "pasado"
      elif token.lexema == buscarRegla(val.reglas, "tiempo.futuro.marcador"):
        tiempo = "futuro"
    of tkOzhNegacion: negado = true
    of tkOzhInterrogativo:
      interrogativo = equivalentesEs(formas, token.concepto)
      conceptoInterrogativo = token.concepto
    else: discard
  if verbo.len > 0:
    verbo.add(" [" & tiempo & "]")
    if negado: verbo = "no " & verbo
  result.lecturas = reconstruir(unidades, verbo, interrogativo, conceptoInterrogativo,
    buscarRegla(val.reglas, "poseedor.posicion") == "antes_poseido")
  if result.lecturas.len > 1:
    result.advertencias.add("Hay varias interpretaciones sintacticas posibles.")
  if result.lecturas.len == 0:
    result.advertencias.add("No se pudo reconstruir la estructura; se conservan las glosas.")
  result.advertencias.add("Ozh no conserva siempre el numero nominal ni la clusividad.")
  var pregunta = false
  for token in analisis.tokens:
    if token.tipo == tkOzhVerbo and token.esPreguntaPrefijo: pregunta = true
  completarOraciones(db, versionId, formas, pregunta, result)
  result.valido = true

proc main() =
  if paramCount() != 3:
    quit("Uso: retrotraduccion <kethari|ozh> <texto> <rutaBD>", QuitFailure)
  let db = abrirBase(paramStr(3))
  defer: cerrarBase(db)
  let versionId = obtenerVersionActual(db).id
  let retro =
    case paramStr(1).toLowerAscii()
    of "kethari": retroKethari(db, versionId, paramStr(2))
    of "ozh": retroOzh(db, versionId, paramStr(2))
    else: ResultadoRetro(motivo: "Idioma no soportado")
  if not retro.valido:
    quit("Retenida: " & retro.motivo, QuitFailure)
  echo "Estructura: ", retro.estructura
  for glosa in retro.glosas:
    echo glosa
  echo ""
  echo "Interpretaciones en orden espanol:"
  for lectura in retro.lecturas:
    echo "  - ", lectura
  echo ""
  echo "Oraciones posibles en espanol:"
  for oracion in retro.oraciones:
    echo "  - ", oracion
  for advertencia in retro.advertencias:
    echo "  Nota: ", advertencia

when isMainModule:
  main()
