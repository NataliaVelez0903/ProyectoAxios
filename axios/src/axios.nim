import std/[os, strutils, options]
import db_connector/db_sqlite
import base_datos
import normalizador
import lexico
import morfologia
import perifrasis
import analisis_palabras
import registro_correcciones
import datos_destino
import representacion_intermedia
import sintactico
import generador_kethari
import generador_ozh
import validador_kethari
import validador_ozh
import validador_semantico
import retrotraduccion
import cargar_conocimiento

when defined(windows):
  proc setConsoleOutputCP(wCodePageID: uint32): int32 {.stdcall, dynlib: "kernel32", importc: "SetConsoleOutputCP".}
  proc setConsoleCP(wCodePageID: uint32): int32 {.stdcall, dynlib: "kernel32", importc: "SetConsoleCP".}

proc mostrarUso() =
  echo "Proyecto Axios — Traductor Espanol -> Kethari / Ozh"
  echo ""
  echo "Ordenes disponibles:"
  echo "  axios traducir \"<pregunta>\" [--traza] [--evidencia directo|reportado|inferido] [--version <v>] [--bd <ruta>]"
  echo "  axios retrotraducir <kethari|ozh> \"<texto>\" [--traza] [--version <v>] [--bd <ruta>]"
  echo "  axios cargar <archivo> [--fecha <YYYY-MM-DD>] [--bd <ruta>]"
  echo "  axios historial [desde <fecha>] [--bd <ruta>]"
  echo "  axios palabra <termino> [en <fecha>] [--bd <ruta>]"
  echo ""
  echo "Opciones globales:"
  echo "  --bd <ruta>   Ruta a la base SQLite (por defecto: BD/datos/BaseAxios_verificada.db)"
  echo "  --traza       Muestra la salida detallada de las 8 fases del pipeline"

proc resolverRutaBD(rutaFlag: string): string =
  if rutaFlag.len > 0:
    return rutaFlag

  let envRuta = getEnv("AXIOS_BD")

  if envRuta.len > 0:
    return envRuta

  let candidatas = [
    "BD/datos/BaseAxios_verificada.db",
    "axios/BD/datos/BaseAxios_verificada.db",
    parentDir(getAppDir()) / "BD" / "datos" /
      "BaseAxios_verificada.db"
  ]

  for candidata in candidatas:
    if fileExists(candidata):
      return candidata

  result = candidatas[2]

proc parsearEvidencia(texto: string): EvidenciaSemantica =
  case texto.toLowerAscii().strip()
  of "directo", "directa", "observado", "zi": evObservacionDirecta
  of "reportado", "reportada", "mar": evReportado
  of "inferido", "inferida", "deducido", "tho": evInferido
  of "": evNoEspecificada
  else:
    raise newException(ValueError, "Evidencia no reconocida: " & texto & " (use directo|reportado|inferido)")

proc formatearTokens(tokens: openArray[Token]): string =
  var partes: seq[string] = @[]
  for t in tokens:
    partes.add($t.tipo & "('" & t.lexema & "'@" & $t.inicio & ".." & $t.fin & ")")
  result = partes.join(", ")

proc formatearNumeros(analisis: ResultadoAnalisis): string =
  if analisis.numeros.len == 0:
    return "ninguno"
  var partes: seq[string] = @[]
  for n in analisis.numeros:
    let v = if n.valor.isSome: $n.valor.get() else: "none"
    partes.add("'" & n.texto & "'=" & v & "[" & $n.estado & "]")
  result = partes.join(", ")

proc formatearMorfologia(analisis: ResultadoAnalisis): string =
  var partes: seq[string] = @[]
  for ap in analisis.palabras:
    for v in ap.interpretaciones:
      partes.add(
        ap.token.lexema & "->" & v.infinitivo &
        "(raiz=" & v.raiz & ",p=" & $v.persona & "," & v.numero & "," & v.tiempo & ")"
      )
  for per in analisis.perifrasis:
    partes.add(
      "PERIFRASIS('" & per.texto & "'->" & per.principal.infinitivo &
      ",p=" & $per.persona & "," & per.numero & "," & per.tiempo & ")"
    )
  if partes.len == 0:
    return "sin formas verbales"
  result = partes.join("; ")

proc ejecutarTraducir(
  db: DbConn,
  pregunta: string,
  versionNombreOpt: string,
  evidencia: EvidenciaSemantica,
  modoTraza: bool
) =
  let verInfo =
    if versionNombreOpt.len > 0:
      let vid = obtenerVersion(db, versionNombreOpt)
      obtenerVersionConFecha(db, vid)
    else:
      let act = obtenerVersionActual(db)
      obtenerVersionConFecha(db, act.id)

  let versionId = verInfo.id

  # Cargar conocimiento y reglas dinamicamente desde SQLite (cero hardcoding).
  let rNorm = cargarReglasNormalizacion(db, versionId)
  let rNum = cargarReglasNumericas(db, versionId)
  let rMorf = cargarReglasMorfologicas(db, versionId)
  let rSint = cargarReglasSintaxis(db, versionId)
  let palabras = cargarVocabularioEspanol(db, versionId)
  let verbos = cargarVerbosEspanol(db, versionId)
  let sustantivos = cargarSustantivosEspanol(db, versionId)
  let ctx = cargarContexto(db, versionId)
  let genK = cargarGenerador(db, versionId, "kethari")
  let genO = cargarGenerador(db, versionId, "ozh")
  let valK = cargarValidadorKethari(db, versionId)
  let valO = cargarValidadorOzh(db, versionId)

  # Condicion #1 de Axios: ninguna pregunta se pierde.
  let preguntaId = registrarPregunta(db, versionId, pregunta)

  # FASE 1: Normalizador (minusculas, espacios, miles con punto, signos).
  let textoNorm = normalizar(pregunta, rNorm)
  let claveBusq = crearClaveBusqueda(textoNorm, rNorm)
  guardarNormalizacion(db, preguntaId, textoNorm)

  # FASE 2: Analizador lexico (AFD manual) + reconocimiento numerico.
  let analisisInicial = analizarTexto(
    pregunta, palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
  )
  let resumenLexico =
    "tokens=[" & formatearTokens(analisisInicial.tokens) &
    "] | numeros=[" & formatearNumeros(analisisInicial) & "]"
  guardarTraza(db, preguntaId, "analisis_lexico", textoNorm, resumenLexico, "ok")

  # FASE 3: Corrector ortografico (Levenshtein propio, no altera palabras validas).
  let selecciones = seleccionarCorreccionesAutomaticas(analisisInicial, rSint)
  let resCorr = guardarCorrecciones(db, preguntaId, versionId, analisisInicial, selecciones)

  var analisisFinal = analisisInicial
  if resCorr.correcciones.len > 0:
    analisisFinal = analizarTexto(
      resCorr.textoCorregido, palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
    )
    analisisFinal.original = pregunta

  # FASE 4: Morfologia verbal y perifrasis ir + a + infinitivo.
  let resumenMorf = formatearMorfologia(analisisFinal)
  guardarTraza(db, preguntaId, "morfologia_verbal", resCorr.textoCorregido, resumenMorf, "ok")

  # FASE 5: Analizador sintactico del espanol (descendente recursivo fiel a BNF).
  let resSint = parseOracion(ctx, analisisFinal)
  var ri = resSint.ri
  ri.evidencia = evidencia
  let estadoSintTraza =
    case resSint.estado
    of ceValido: "ok"
    of ceRetendido: "retenida"
    of ceError: "error"
  let salidaSint =
    if resSint.motivo.len > 0: $resSint.estado & " (" & resSint.motivo & ")"
    else: $resSint.estado
  guardarTraza(db, preguntaId, "analisis_sintactico", resCorr.textoCorregido, salidaSint, estadoSintTraza)

  # FASE 6: Representacion intermedia (IR independiente de Kethari y Ozh).
  let riTexto = serializarRI(ri)
  guardarTraza(db, preguntaId, "representacion_intermedia", salidaSint, riTexto, estadoSintTraza)

  # FASE 7: Generadores Kethari y Ozh desde reglas de SQLite.
  let candK = generarKethari(genK, ri)
  let candO = generarOzh(genO, ri)
  let salidaGen =
    "kethari=[" & $candK.estado & "] " & candK.texto &
    (if candK.motivo.len > 0: " (" & candK.motivo & ")" else: "") &
    " || ozh=[" & $candO.estado & "] " & candO.texto &
    (if candO.motivo.len > 0: " (" & candO.motivo & ")" else: "")
  let estadoGenTraza =
    if candK.estado == ceValido and candO.estado == ceValido: "ok"
    else: "retenida"
  guardarTraza(db, preguntaId, "generacion", riTexto, salidaGen, estadoGenTraza)
  # FASE 8: Validacion lexica, sintactica y semantica.

  var estadoK = "retenida"
  var textoKFinal = ""
  var detalleK = candK.motivo

  if candK.estado == ceValido:
    let vk = validarKethari(valK, candK.texto)

    if vk.valido:
      var errorSemK = validarPredicadoKethari(ri, vk)

      if errorSemK.len == 0:
        errorSemK = validarEntidadesKethari(
          ri,
          valK,
          vk
        )
      if errorSemK.len == 0:
        errorSemK = validarClusividadKethari(ri, valK, vk)

      if errorSemK.len == 0:
        errorSemK = validarCantidadesKethari(ri, valK, vk)

      if errorSemK.len == 0:
        estadoK = "valida"
        textoKFinal = candK.texto
        detalleK = "Aprobada por validador Kethari (" &
          vk.estructura & ") y validacion semantica del predicado, entidades y cantidades"
      else:
        estadoK = "invalida"
        textoKFinal = ""
        detalleK = "Bloqueada por validacion semantica: " &
          errorSemK
    else:
      estadoK = "invalida"
      textoKFinal = ""
      detalleK = "Bloqueada por validador Kethari: " &
        vk.motivo

  elif candK.estado == ceError:
    estadoK = "error"

  var estadoO = "retenida"
  var textoOFinal = ""
  var detalleO = candO.motivo

  if candO.estado == ceValido:
    let vo = validarOzh(valO, candO.texto)

    if vo.valido:
      var errorSemO = validarPredicadoOzh(ri, valO, vo)

      if errorSemO.len == 0:
        errorSemO = validarEntidadesOzh(
          ri,
          valO,
          vo
        )

      if errorSemO.len == 0:
        errorSemO = validarEvidencialidadOzh(ri, valO, vo)

      if errorSemO.len == 0:
        errorSemO = validarCantidadesOzh(ri, valO, vo)

      if errorSemO.len == 0:
        estadoO = "valida"
        textoOFinal = candO.texto
        detalleO = "Aprobada por validador Ozh (" &
          vo.estructura & ") y validacion semantica del predicado, entidades y cantidades"
      else:
        estadoO = "invalida"
        textoOFinal = ""
        detalleO = "Bloqueada por validacion semantica: " & errorSemO
    else:
      estadoO = "invalida"
      textoOFinal = ""
      detalleO = "Bloqueada por validador Ozh: " & vo.motivo

  elif candO.estado == ceError:
    estadoO = "error"

  guardarResultadoTraduccion(db, preguntaId, "kethari", textoKFinal, estadoK, detalleK)
  guardarResultadoTraduccion(db, preguntaId, "ozh", textoOFinal, estadoO, detalleO)

  let salidaVal =
    "kethari=" & estadoK & " (" & detalleK & ") || ozh=" & estadoO & " (" & detalleO & ")"
  let estadoValTraza =
    if estadoK == "valida" and estadoO == "valida": "ok"
    elif estadoK == "invalida" or estadoO == "invalida": "error"
    else: "retenida"
  guardarTraza(db, preguntaId, "validacion", salidaGen, salidaVal, estadoValTraza)

  # Finalizar estado global de la pregunta (respeta trigger preguntas_completar).
  var estadoPregunta = "retenida"
  var detallePregunta = ""
  if estadoK == "valida" and estadoO == "valida":
    estadoPregunta = "completada"
    detallePregunta = "Ambas traducciones validadas por round-trip."
  elif resSint.estado == ceError:
    estadoPregunta = "error"
    detallePregunta = resSint.motivo
  else:
    var notas: seq[string] = @[]
    if estadoK != "valida": notas.add("Kethari(" & estadoK & "): " & detalleK)
    if estadoO != "valida": notas.add("Ozh(" & estadoO & "): " & detalleO)
    detallePregunta = notas.join(" | ")

  finalizarPregunta(db, preguntaId, riTexto, estadoPregunta, detallePregunta)

  # Impresion en modo traza (las 8 fases).
  if modoTraza:
    echo "================================================================"
    echo "MODO TRAZA — EXPEDIENTE AXIOS (Pregunta #" & $preguntaId & " | Version: " & verInfo.nombre & ")"
    echo "================================================================"
    echo "[FASE 1/8] Normalizador"
    echo "  Entrada:     ", pregunta
    echo "  Normalizado: ", textoNorm
    echo "  Clave busq.: ", claveBusq
    echo ""
    echo "[FASE 2/8] Analizador lexico (AFD manual) y numeros"
    echo "  Tokens:      ", formatearTokens(analisisInicial.tokens)
    echo "  Numeros:     ", formatearNumeros(analisisInicial)
    echo ""
    echo "[FASE 3/8] Corrector ortografico (Levenshtein)"
    if resCorr.correcciones.len == 0:
      echo "  Correcciones: ninguna (palabras validas conservadas)"
    else:
      for c in resCorr.correcciones:
        echo "  - '", c.original, "' -> '", c.reemplazo,
             "' (pos ", c.inicio, "..", c.fin, ", dist=", c.distancia, ")"
      echo "  Texto corr.: ", resCorr.textoCorregido
    echo ""
    echo "[FASE 4/8] Morfologia verbal y perifrasis"
    echo "  Analisis:    ", resumenMorf
    echo ""
    echo "[FASE 5/8] Analizador sintactico (Descendente Recursivo BNF)"
    echo "  Estado:      ", salidaSint
    if ri.traza.len > 0:
      var pasos: seq[string] = @[]
      for p in ri.traza:
        pasos.add(p.fase & "(" & p.entrada & "->" & p.salida & ")")
      echo "  Derivacion:  ", pasos.join(" -> ")
    echo ""
    echo "[FASE 6/8] Representacion Intermedia (IR)"
    echo "  Arbol/RI:    ", riTexto
    echo ""
    echo "[FASE 7/8] Generadores (Kethari y Ozh)"
    echo "  Kethari:     [", candK.estado, "] ",
         (if candK.texto.len > 0: candK.texto else: "(sin salida)"),
         (if candK.motivo.len > 0: " — " & candK.motivo else: "")
    if candK.reglasUsadas.len > 0:
      echo "    Reglas K:  ", candK.reglasUsadas.join(", ")
    if candK.traza.len > 0:
      echo "    Notas K:   ", candK.traza.join("; ")
    echo "  Ozh:         [", candO.estado, "] ",
         (if candO.texto.len > 0: candO.texto else: "(sin salida)"),
         (if candO.motivo.len > 0: " — " & candO.motivo else: "")
    if candO.reglasUsadas.len > 0:
      echo "    Reglas O:  ", candO.reglasUsadas.join(", ")
    if candO.traza.len > 0:
      echo "    Notas O:   ", candO.traza.join("; ")
    echo ""
    echo "[FASE 8/8] Validador independiente (Round-Trip)"
    echo "  Kethari:     [", estadoK.toUpperAscii(), "] ", detalleK
    echo "  Ozh:         [", estadoO.toUpperAscii(), "] ", detalleO
    echo "================================================================"
    echo ""

  # Resultado final visible siempre.
  echo "Pregunta #", preguntaId, " | Version: ", verInfo.nombre, " | Estado: ", estadoPregunta
  echo "Original:  ", pregunta
  if resCorr.correcciones.len > 0:
    echo "Corregido: ", resCorr.textoCorregido
  echo "Kethari:   [", estadoK.toUpperAscii(), "] ",
       (if estadoK == "valida": textoKFinal else: detalleK)
  echo "Ozh:       [", estadoO.toUpperAscii(), "] ",
       (if estadoO == "valida": textoOFinal else: detalleO)

proc ejecutarRetrotraducir(
  db: DbConn,
  idioma: string,
  texto: string,
  versionNombreOpt: string,
  modoTraza: bool
) =
  let versionId =
    if versionNombreOpt.len > 0:
      obtenerVersion(db, versionNombreOpt)
    else:
      obtenerVersionActual(db).id

  let retro =
    case idioma.toLowerAscii()
    of "kethari": retroKethari(db, versionId, texto)
    of "ozh": retroOzh(db, versionId, texto)
    else:
      raise newException(ValueError, "Idioma no soportado. Use kethari u ozh.")

  echo "RETROTRADUCCION AXIOS"
  echo "Idioma: ", idioma
  echo "Entrada: ", texto
  if not retro.valido:
    echo "Estado: RETENIDA"
    echo "Motivo: ", retro.motivo
    return

  echo "Estado: ANALISIS VALIDO"
  echo "Estructura: ", retro.estructura
  if modoTraza:
    echo "Reconocimiento de palabras:"
    for glosa in retro.glosas:
      echo "  - ", glosa

  echo "Interpretaciones semanticas:"
  for lectura in retro.lecturas:
    echo "  - ", lectura

  echo "Oraciones posibles en espanol:"
  if retro.oraciones.len == 0:
    echo "  No se pudo reconstruir una oracion completa."
  else:
    for oracion in retro.oraciones:
      echo "  - ", oracion

  for advertencia in retro.advertencias:
    echo "  Nota: ", advertencia

proc ejecutarCargar(db: DbConn, archivo: string, fechaExplicita: string) =
  let res = cargarArchivoConocimiento(db, archivo, fechaExplicita)
  echo "Carga aplicada con exito (sin recompilar)"
  echo "  Carga ID:       ", res.cargaId
  echo "  Archivo:        ", res.rutaResuelta
  echo "  Nueva version:  ", res.versionNombre, " (id=", res.versionId, ")"
  echo "  Fecha version:  ", res.versionFecha
  echo "  Senales:        ", res.senalesProcesadas, " procesadas (", res.senalesNuevas, " nuevas)"
  echo "  Correcciones:   ", res.correccionesAplicadas
  echo "  Detalle:        ", res.detalle

proc ejecutarHistorial(db: DbConn, desdeFecha: string) =
  let registros = consultarHistorial(db, desdeFecha)
  if desdeFecha.len > 0:
    echo "Historial de traducciones (desde ", desdeFecha, "):"
  else:
    echo "Historial completo de traducciones:"

  if registros.len == 0:
    echo "  (No hay preguntas registradas para el criterio indicado.)"
    return

  for r in registros:
    echo "----------------------------------------------------------------"
    echo "#", r.preguntaId, " | ", r.recibidaEn, " | Version: ", r.versionNombre, " | Estado: ", r.estado
    echo "  Pregunta:  ", r.textoOriginal
    if r.numCorrecciones > 0 and r.textoCorregido.len > 0:
      echo "  Corregido: ", r.textoCorregido, " (", r.numCorrecciones, " correcciones)"
    echo "  Kethari:   [", r.kethariEstado.toUpperAscii(), "] ",
         (if r.kethariTexto.len > 0: r.kethariTexto else: r.kethariDetalle)
    echo "  Ozh:       [", r.ozhEstado.toUpperAscii(), "] ",
         (if r.ozhTexto.len > 0: r.ozhTexto else: r.ozhDetalle)
  echo "----------------------------------------------------------------"
  echo "Total registros: ", registros.len

proc ejecutarPalabra(db: DbConn, termino: string, fecha: string) =
  let res = consultarPalabra(db, termino, fecha)
  echo "Consulta lexica: '", res.termino, "'"
  echo "  Version consultada: ", res.versionNombre, " (vigente desde ", res.versionFecha, ")"
  if res.fechaConsultada.len > 0:
    echo "  Fecha solicitada:   ", res.fechaConsultada

  if res.conceptos.len == 0:
    echo "  Sin registros documentados para '", res.termino, "' en esta version."
  else:
    for c in res.conceptos:
      echo ""
      echo "  Concepto: ", c.concepto
      echo "    Descripcion: ", c.descripcion
      echo "    Espanol:     ", (if c.espanol.len > 0: c.espanol.join(", ") else: "(sin equivalente documentado)")
      echo "    Kethari:     ", (if c.kethari.len > 0: c.kethari.join(", ") else: "(sin equivalente documentado)")
      echo "    Ozh:         ", (if c.ozh.len > 0: c.ozh.join(", ") else: "(sin equivalente documentado)")
      if c.fuentes.len > 0:
        echo "    Fuentes:     ", c.fuentes.join(" | ")
      if c.notas.len > 0:
        echo "    Notas:       ", c.notas.join(" | ")

  if res.cambiosHistoricos.len > 0:
    echo ""
    echo "  Historial de cambios lexicos:"
    for ch in res.cambiosHistoricos:
      echo "    - [", ch.vigenteDesde, " | ", ch.versionNombre, "] ",
           ch.idioma, " '", ch.forma, "': '", ch.significadoAnterior,
           "' -> '", ch.significadoNuevo, "'"

proc main() =
  when defined(windows):
    discard setConsoleOutputCP(65001)
    discard setConsoleCP(65001)
  let args = commandLineParams()
  if args.len == 0:
    mostrarUso()
    return

  var rutaBdFlag = ""
  var modoTraza = false
  var evidenciaFlag = ""
  var versionFlag = ""
  var fechaFlag = ""
  var posicionales: seq[string] = @[]

  var i = 0
  while i < args.len:
    let a = args[i]
    case a
    of "--traza", "-t":
      modoTraza = true
    of "--bd":
      if i + 1 >= args.len:
        raise newException(ValueError, "Falta la ruta despues de --bd")
      inc i
      rutaBdFlag = args[i]
    of "--evidencia":
      if i + 1 >= args.len:
        raise newException(ValueError, "Falta el valor despues de --evidencia")
      inc i
      evidenciaFlag = args[i]
    of "--version":
      if i + 1 >= args.len:
        raise newException(ValueError, "Falta el nombre despues de --version")
      inc i
      versionFlag = args[i]
    of "--fecha", "--desde", "--en":
      if i + 1 >= args.len:
        raise newException(ValueError, "Falta la fecha despues de " & a)
      inc i
      fechaFlag = args[i]
    of "--help", "-h", "ayuda":
      mostrarUso()
      return
    else:
      posicionales.add(a)
    inc i

  if posicionales.len == 0:
    mostrarUso()
    return

  let orden = posicionales[0].toLowerAscii()
  let rutaBD = resolverRutaBD(rutaBdFlag)
  let db = abrirBase(rutaBD)
  defer: cerrarBase(db)

  case orden
  of "traducir":
    if posicionales.len < 2:
      raise newException(ValueError, "Uso: axios traducir \"<pregunta>\" [--traza]")
    let pregunta = posicionales[1 .. ^1].join(" ")
    let ev = parsearEvidencia(evidenciaFlag)
    ejecutarTraducir(db, pregunta, versionFlag, ev, modoTraza)

  of "retrotraducir":
    if posicionales.len < 3:
      raise newException(ValueError, "Uso: axios retrotraducir <kethari|ozh> <texto>")
    ejecutarRetrotraducir(db, posicionales[1], posicionales[2 .. ^1].join(" "), versionFlag, modoTraza)

  of "cargar":
    if posicionales.len < 2:
      raise newException(ValueError, "Uso: axios cargar <archivo>")
    ejecutarCargar(db, posicionales[1], fechaFlag)

  of "historial":
    var desde = fechaFlag
    if posicionales.len >= 3 and posicionales[1].toLowerAscii() == "desde":
      desde = posicionales[2 .. ^1].join(" ")
    elif posicionales.len >= 2 and desde.len == 0:
      desde = posicionales[1 .. ^1].join(" ")
    ejecutarHistorial(db, desde)

  of "palabra":
    if posicionales.len < 2:
      raise newException(ValueError, "Uso: axios palabra <termino> [en <fecha>]")
    var idxEn = -1
    for k in 2 ..< posicionales.len:
      if posicionales[k].toLowerAscii() == "en":
        idxEn = k
        break
    var termino: string
    var fecha = fechaFlag
    if idxEn != -1:
      termino = posicionales[1 ..< idxEn].join(" ")
      if idxEn + 1 < posicionales.len:
        fecha = posicionales[idxEn + 1 .. ^1].join(" ")
    else:
      termino = posicionales[1 .. ^1].join(" ")
    ejecutarPalabra(db, termino, fecha)

  else:
    stderr.writeLine("Orden desconocida: ", posicionales[0])
    mostrarUso()
    quit(QuitFailure)

when isMainModule:
  try:
    main()
  except CatchableError as error:
    stderr.writeLine("Error: ", error.msg)
    quit(QuitFailure)
