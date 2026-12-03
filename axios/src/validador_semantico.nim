import datos_destino
import representacion_intermedia
import validador_kethari
import validador_ozh
import std/[options, strutils]


proc grupoTemporal(tiempo: TiempoGr): string =
  case tiempo
  of tgPreterito, tgImperfecto, tgProspectivoPasado:
    result = "pasado"

  of tgFuturo, tgFuturoPerifrastico:
    result = "futuro"

  of tgPresente:
    result = "presente"

  else:
    result = "desconocido"


proc validarPredicadoKethari*(
  ri: RepresentacionIntermedia,
  validacion: ResultadoValidacion
): string =

  if not validacion.valido:
    return validacion.motivo

  var cantidadVerbos = 0

  for token in validacion.tokens:
    if token.tipo == tkKethVerbo:
      inc cantidadVerbos

      # Comprobar el concepto del verbo.
      if token.concepto != ri.verbo.concepto:
        return "Kethari: el concepto verbal no coincide"

      # Comprobar la negacion.
      if token.esNegado != ri.verbo.negado:
        return "Kethari: se altero la negacion original"

      # Comprobar el tiempo verbal.
      if token.tiempo != grupoTemporal(ri.verbo.tiempo):
        return "Kethari: se altero el tiempo verbal"

  # Las frases nominales no necesitan verbo.
  if ri.verbo.concepto.len == 0:
    if cantidadVerbos != 0:
      return "Kethari: verbo inesperado"

  elif cantidadVerbos != 1:
    return "Kethari: cantidad incorrecta de verbos"

  return ""


proc validarPredicadoOzh*(
  ri: RepresentacionIntermedia,
  validador: ValidadorOzh,
  validacion: ResultadoValidacionOzh
): string =

  if not validacion.valido:
    return validacion.motivo

  var cantidadVerbos = 0
  var negado = false
  var tiempoDetectado = "presente"

  let marcadorPasado = buscarRegla(
    validador.reglas,
    "tiempo.pasado.marcador"
  )

  let marcadorFuturo = buscarRegla(
    validador.reglas,
    "tiempo.futuro.marcador"
  )

  for token in validacion.tokens:
    case token.tipo

    of tkOzhVerbo:
      inc cantidadVerbos

      if token.concepto != ri.verbo.concepto:
        return "Ozh: el concepto verbal no coincide"

    of tkOzhNegacion:
      negado = true

    of tkOzhTiempo:
      if token.lexema == marcadorPasado:
        tiempoDetectado = "pasado"

      elif token.lexema == marcadorFuturo:
        tiempoDetectado = "futuro"

      else:
        return "Ozh: marcador temporal desconocido"

    else:
      discard

  # Comprobar las frases nominales.
  if ri.verbo.concepto.len == 0:
    if cantidadVerbos != 0:
      return "Ozh: verbo inesperado"

    return ""

  if cantidadVerbos != 1:
    return "Ozh: cantidad incorrecta de verbos"

  if negado != ri.verbo.negado:
    return "Ozh: se altero la negacion original"

  if tiempoDetectado != grupoTemporal(ri.verbo.tiempo):
    return "Ozh: se altero el tiempo verbal"

  return ""

proc agregarConceptos(
  conceptos: var seq[string],
  entidad: Entidad,
  posicionPoseedor: string
) =
  if entidad.concepto.len == 0:
    return

  # Los interrogativos se comprueban por separado.
  if entidad.categoria == "interrogativo":
    return

  if entidad.posesion.isSome and
     posicionPoseedor == "antes_poseido":
    conceptos.add(
      entidad.posesion.get().poseedorConcepto
    )

  conceptos.add(entidad.concepto)

  if entidad.posesion.isSome and
     posicionPoseedor == "despues_poseido":
    conceptos.add(
      entidad.posesion.get().poseedorConcepto
    )


proc conceptosEsperados(
  ri: RepresentacionIntermedia,
  reglas: openArray[ReglaDestino]
): seq[string] =
  let posicionPoseedor = buscarRegla(
    reglas,
    "poseedor.posicion"
  )

  # Las frases nominales no tienen verbo.
  if ri.verbo.concepto.len == 0:
    agregarConceptos(
      result,
      ri.sujeto,
      posicionPoseedor
    )
    return

  let orden = buscarRegla(reglas, "orden")

  for componente in orden.split(','):
    case componente.strip()
    of "sujeto":
      agregarConceptos(
        result,
        ri.sujeto,
        posicionPoseedor
      )

    of "objeto":
      agregarConceptos(
        result,
        ri.objeto,
        posicionPoseedor
      )

    else:
      discard


proc validarEntidadesKethari*(
  ri: RepresentacionIntermedia,
  validador: ValidadorKethari,
  validacion: ResultadoValidacion
): string =
  if not validacion.valido:
    return validacion.motivo

  let esperados = conceptosEsperados(
    ri,
    validador.reglas
  )

  var obtenidos: seq[string] = @[]
  var interrogativos: seq[string] = @[]
  var esPregunta = false

  for token in validacion.tokens:
    case token.tipo
    of tkKethPronombre, tkKethSustantivo:
      obtenidos.add(token.concepto)

    of tkKethInterrogativo:
      interrogativos.add(token.concepto)

    of tkKethParticulaPregunta:
      esPregunta = true

    else:
      discard

  if esperados != obtenidos:
    return "Kethari: entidades alteradas. Esperadas: " &
      esperados.join(", ") &
      " | Obtenidas: " & obtenidos.join(", ")

  let interrogativosEsperados =
    if ri.interrogativo.len > 0:
      @[ri.interrogativo]
    else:
      newSeq[string]()

  if interrogativos != interrogativosEsperados:
    return "Kethari: interrogativo alterado"

  if esPregunta != (ri.tipo != toAfirmacion):
    return "Kethari: tipo de oracion alterado"

  return ""


proc validarEntidadesOzh*(
  ri: RepresentacionIntermedia,
  validador: ValidadorOzh,
  validacion: ResultadoValidacionOzh
): string =
  if not validacion.valido:
    return validacion.motivo

  let esperados = conceptosEsperados(
    ri,
    validador.reglas
  )

  var obtenidos: seq[string] = @[]
  var interrogativos: seq[string] = @[]
  var esPregunta = false

  for token in validacion.tokens:
    case token.tipo
    of tkOzhPronombre, tkOzhSustantivo:
      obtenidos.add(token.concepto)

    of tkOzhInterrogativo:
      interrogativos.add(token.concepto)

    of tkOzhVerbo:
      esPregunta = token.esPreguntaPrefijo

    else:
      discard

  if esperados != obtenidos:
    return "Ozh: entidades alteradas. Esperadas: " &
      esperados.join(", ") &
      " | Obtenidas: " & obtenidos.join(", ")

  let interrogativosEsperados =
    if ri.interrogativo.len > 0:
      @[ri.interrogativo]
    else:
      newSeq[string]()

  if interrogativos != interrogativosEsperados:
    return "Ozh: interrogativo alterado"

  if esPregunta != (ri.tipo != toAfirmacion):
    return "Ozh: tipo de oracion alterado"

  return ""

proc firmaEntidadNumerica(
  entidad: Entidad,
  reglas: openArray[ReglaDestino],
  comprobarPlural: bool
): seq[string] =

  if entidad.concepto.len == 0:
    return

  if entidad.categoria == "interrogativo":
    return

  var nucleo = "entidad:" & entidad.concepto

  # Comprobar el plural cuando el idioma lo representa.
  if comprobarPlural and entidad.categoria == "sustantivo":
    let pluralConNumero =
      buscarRegla(reglas, "plural.con_numero") == "1"

    let esPlural =
      entidad.numero == ngPlural or
      (
        entidad.cantidad.isSome and
        entidad.cantidad.get().valor > 1 and
        pluralConNumero
      )

    nucleo = nucleo & ":plural=" & $esPlural

  result.add(nucleo)

  # Incorporar el poseedor en su posicion correspondiente.
  if entidad.posesion.isSome:
    let poseedor =
      "entidad:" & entidad.posesion.get().poseedorConcepto

    let posicion = buscarRegla(
      reglas,
      "poseedor.posicion"
    )

    if posicion == "antes_poseido":
      result.insert(poseedor, 0)

    elif posicion == "despues_poseido":
      result.add(poseedor)

  # Incorporar la cantidad numerica.
  if entidad.cantidad.isSome:
    let cantidad =
      "numero:" & $entidad.cantidad.get().valor

    let posicion = buscarRegla(
      reglas,
      "numero.posicion"
    )

    if posicion == "antes_sustantivo":
      result.insert(cantidad, 0)

    elif posicion == "despues_sustantivo":
      result.add(cantidad)


proc firmaNumericaEsperada(
  ri: RepresentacionIntermedia,
  reglas: openArray[ReglaDestino],
  comprobarPlural: bool
): seq[string] =

  # Procesar frases nominales.
  if ri.verbo.concepto.len == 0:
    return firmaEntidadNumerica(
      ri.sujeto,
      reglas,
      comprobarPlural
    )

  let orden = buscarRegla(reglas, "orden")

  for componente in orden.split(','):
    case componente.strip()

    of "sujeto":
      result.add(
        firmaEntidadNumerica(
          ri.sujeto,
          reglas,
          comprobarPlural
        )
      )

    of "objeto":
      result.add(
        firmaEntidadNumerica(
          ri.objeto,
          reglas,
          comprobarPlural
        )
      )

    else:
      discard


proc validarCantidadesKethari*(
  ri: RepresentacionIntermedia,
  validador: ValidadorKethari,
  validacion: ResultadoValidacion
): string =

  if not validacion.valido:
    return validacion.motivo

  let esperada = firmaNumericaEsperada(
    ri,
    validador.reglas,
    true
  )

  var obtenida: seq[string] = @[]

  for token in validacion.tokens:
    case token.tipo

    of tkKethNumero:
      if token.valorNumerico.isNone:
        return "Kethari: cantidad numerica invalida"

      obtenida.add(
        "numero:" & $token.valorNumerico.get()
      )

    of tkKethPronombre:
      obtenida.add(
        "entidad:" & token.concepto
      )

    of tkKethSustantivo:
      obtenida.add(
        "entidad:" & token.concepto &
        ":plural=" & $token.esPlural
      )

    else:
      discard

  if esperada != obtenida:
    return "Kethari: cantidad o plural alterado. " &
      "Esperado: " & esperada.join(", ") &
      " | Obtenido: " & obtenida.join(", ")

  return ""


proc validarCantidadesOzh*(
  ri: RepresentacionIntermedia,
  validador: ValidadorOzh,
  validacion: ResultadoValidacionOzh
): string =

  if not validacion.valido:
    return validacion.motivo

  let esperada = firmaNumericaEsperada(
    ri,
    validador.reglas,
    false
  )

  var obtenida: seq[string] = @[]

  for token in validacion.tokens:
    case token.tipo

    of tkOzhNumero:
      if token.valorNumerico.isNone:
        return "Ozh: cantidad numerica invalida"

      obtenida.add(
        "numero:" & $token.valorNumerico.get()
      )

    of tkOzhPronombre, tkOzhSustantivo:
      obtenida.add(
        "entidad:" & token.concepto
      )

    else:
      discard

  if esperada != obtenida:
    return "Ozh: cantidad numerica alterada. " &
      "Esperado: " & esperada.join(", ") &
      " | Obtenido: " & obtenida.join(", ")

  return ""

proc validarEvidencialidadOzh*(
  ri: RepresentacionIntermedia,
  validador: ValidadorOzh,
  validacion: ResultadoValidacionOzh
): string =

  if not validacion.valido:
    return validacion.motivo

  # Las frases nominales no llevan evidencial.
  if ri.verbo.concepto.len == 0:
    return ""

  let clave =
    case ri.evidencia
    of evObservacionDirecta:
      "evidencial.directo"
    of evReportado:
      "evidencial.reportado"
    of evInferido:
      "evidencial.inferido"
    of evNoEspecificada:
      buscarRegla(
        validador.reglas,
        "evidencial.defecto"
      )

  if clave notin [
    "evidencial.directo",
    "evidencial.reportado",
    "evidencial.inferido"
  ]:
    return "Ozh: politica evidencial invalida"

  let esperada = buscarRegla(
    validador.reglas,
    clave
  )

  if esperada.len == 0:
    return "Ozh: falta regla evidencial en SQLite"

  var obtenidas: seq[string] = @[]

  for token in validacion.tokens:
    if token.tipo == tkOzhEvidencial:
      obtenidas.add(token.lexema)

  if obtenidas != @[esperada]:
    return "Ozh: evidencialidad alterada. Esperada: " &
      esperada & " | Obtenida: " &
      obtenidas.join(", ")

  return ""


proc pronombresEsperados(
  entidad: Entidad,
  posicionPoseedor: string
): seq[tuple[concepto: string, clusividad: Clusividad]] =

  if entidad.concepto.len == 0 or
     entidad.categoria == "interrogativo":
    return

  if entidad.posesion.isSome and
     posicionPoseedor == "antes_poseido":
    result.add((
      entidad.posesion.get().poseedorConcepto,
      entidad.clusividad
    ))

  if entidad.categoria == "pronombre":
    result.add((
      entidad.concepto,
      entidad.clusividad
    ))

  if entidad.posesion.isSome and
     posicionPoseedor == "despues_poseido":
    result.add((
      entidad.posesion.get().poseedorConcepto,
      entidad.clusividad
    ))


proc validarClusividadKethari*(
  ri: RepresentacionIntermedia,
  validador: ValidadorKethari,
  validacion: ResultadoValidacion
): string =

  if not validacion.valido:
    return validacion.motivo

  let posicionPoseedor = buscarRegla(
    validador.reglas,
    "poseedor.posicion"
  )

  var esperados:
    seq[tuple[concepto: string, clusividad: Clusividad]] = @[]

  if ri.verbo.concepto.len == 0:
    esperados.add(
      pronombresEsperados(
        ri.sujeto,
        posicionPoseedor
      )
    )
  else:
    let orden = buscarRegla(
      validador.reglas,
      "orden"
    )

    for componente in orden.split(','):
      case componente.strip()
      of "sujeto":
        esperados.add(
          pronombresEsperados(
            ri.sujeto,
            posicionPoseedor
          )
        )
      of "objeto":
        esperados.add(
          pronombresEsperados(
            ri.objeto,
            posicionPoseedor
          )
        )
      else:
        discard

  var obtenidos: seq[TokenKethari] = @[]

  for token in validacion.tokens:
    if token.tipo == tkKethPronombre:
      obtenidos.add(token)

  if esperados.len != obtenidos.len:
    return "Kethari: cantidad de pronombres alterada"

  for i in 0 ..< esperados.len:
    let esperado = esperados[i]
    let obtenido = obtenidos[i]

    if esperado.concepto != obtenido.concepto:
      return "Kethari: concepto del pronombre alterado"

    if esperado.clusividad == clNoAplica:
      continue

    let sufijo =
      if esperado.clusividad == clExclusivo:
        ".exclusivo"
      else:
        ".inclusivo"

    let formaEsperada = buscarRegla(
      validador.reglas,
      "pronombre." & esperado.concepto & sufijo
    )

    if formaEsperada.len == 0:
      return "Kethari: falta regla de clusividad"

    if obtenido.lexema != formaEsperada:
      return "Kethari: clusividad alterada. Esperada: " &
        formaEsperada & " | Obtenida: " &
        obtenido.lexema

  return ""