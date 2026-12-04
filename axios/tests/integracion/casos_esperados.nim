import std/[os, strutils]
import base_datos
import registro_correcciones
import datos_destino
import representacion_intermedia
import sintactico
import generador_kethari
import generador_ozh
import validador_kethari
import validador_ozh
import validador_semantico

type
  CasoEsperado* = object
    id*: int
    entrada*: string
    kethariEsperado*: string
    ozhEsperado*: string
    evidencia*: EvidenciaSemantica
    categoria*: string

const casos*: array[38, CasoEsperado] = [
  CasoEsperado(
    id: 1,
    entrada: "Yo quiero agua.",
    kethariEsperado: "an dahl thal",
    ozhEsperado: "lom mar ʔen naʔ",
    evidencia: evNoEspecificada,
    categoria: "afirmacion_svo"
  ),
  CasoEsperado(
    id: 2,
    entrada: "Tú quieres agua.",
    kethariEsperado: "ul dahl thal",
    ozhEsperado: "lom mar sha naʔ",
    evidencia: evNoEspecificada,
    categoria: "afirmacion_2sg"
  ),
  CasoEsperado(
    id: 3,
    entrada: "Nosotros queremos paz.",
    kethariEsperado: "anul parn thal",
    ozhEsperado: "lom mar ʔenka ilu",
    evidencia: evNoEspecificada,
    categoria: "senal_s1_dia2_anul"
  ),
  CasoEsperado(
    id: 4,
    entrada: "Ellos quieren paz.",
    kethariEsperado: "iresh parn thal",
    ozhEsperado: "lom tho oruvi ilu",
    evidencia: evInferido,
    categoria: "senal_s1_dia2_tho"
  ),
  CasoEsperado(
    id: 5,
    entrada: "Ayer enviamos mensajes.",
    kethariEsperado: "anir ombraesh salok",
    ozhEsperado: "ʔoka dra zi ʔenka vesh",
    evidencia: evObservacionDirecta,
    categoria: "desambiguacion_ayer_plural_anir"
  ),
  CasoEsperado(
    id: 6,
    entrada: "Quince naves llegaron.",
    kethariEsperado: "ra-sel kumesh vinok",
    ozhEsperado: "ʔoka sur mar ois-ulo gor",
    evidencia: evNoEspecificada,
    categoria: "senal_s1_dia3_base6_base10"
  ),
  CasoEsperado(
    id: 7,
    entrada: "Llegarán quince naves.",
    kethariEsperado: "ra-sel kumesh vinime",
    ozhEsperado: "venu sur tho ois-ulo gor",
    evidencia: evInferido,
    categoria: "senal_s1_dia3_futuro_vs"
  ),
  CasoEsperado(
    id: 8,
    entrada: "Nosotros no los vimos a ustedes.",
    kethariEsperado: "anir ulesh nukorok",
    ozhEsperado: "ʔoka ne ʔim zi ʔenka shavi",
    evidencia: evObservacionDirecta,
    categoria: "senal_s1_dia4_anir_exclusivo"
  ),
  CasoEsperado(
    id: 9,
    entrada: "No vemos naves.",
    kethariEsperado: "anul kumesh nukor",
    ozhEsperado: "ne ʔim zi ʔenka gor",
    evidencia: evObservacionDirecta,
    categoria: "negacion_plural_sin_numero"
  ),
  CasoEsperado(
    id: 10,
    entrada: "No vimos ninguna nave.",
    kethariEsperado: "anir kum nukorok",
    ozhEsperado: "ʔoka ne ʔim zi ʔenka gor",
    evidencia: evObservacionDirecta,
    categoria: "negacion_determinante"
  ),
  CasoEsperado(
    id: 11,
    entrada: "¿Cuándo vendrán ustedes?",
    kethariEsperado: "kom ulesh vinime ka",
    ozhEsperado: "venu ʔasur mar shavi wem",
    evidencia: evNoEspecificada,
    categoria: "senal_s1_dia5_cuando_futuro"
  ),
  CasoEsperado(
    id: 12,
    entrada: "¿Cuándo vienen ustedes?",
    kethariEsperado: "kom ulesh vin ka",
    ozhEsperado: "ʔasur mar shavi wem",
    evidencia: evReportado,
    categoria: "senal_s1_dia5_ozh"
  ),
  CasoEsperado(
    id: 13,
    entrada: "¿Quién envió el mensaje?",
    kethariEsperado: "sem ombra salok ka",
    ozhEsperado: "ʔoka ʔadra mar vesh wis",
    evidencia: evNoEspecificada,
    categoria: "senal_s1_dia6_quien_sujeto"
  ),
  CasoEsperado(
    id: 14,
    entrada: "Ustedes no hablan.",
    kethariEsperado: "ulesh nular",
    ozhEsperado: "ne tal mar shavi",
    evidencia: evReportado,
    categoria: "senal_s1_dia6_negacion"
  ),
  CasoEsperado(
    id: 15,
    entrada: "Nosotros esperaremos seis ciclos.",
    kethariEsperado: "anul ti-vo lunesh tepime",
    ozhEsperado: "venu bo mar ʔenka sab drüm",
    evidencia: evNoEspecificada,
    categoria: "senal_s1_dia7_seis_base6"
  ),
  CasoEsperado(
    id: 16,
    entrada: "Yo espero seis ciclos.",
    kethariEsperado: "an ti-vo lunesh tep",
    ozhEsperado: "bo mar ʔen sab drüm",
    evidencia: evReportado,
    categoria: "senal_s1_dia7_ozh"
  ),
  CasoEsperado(
    id: 17,
    entrada: "¿Es él una criatura?",
    kethariEsperado: "ir yorr mi ka",
    ozhEsperado: "ʔaha mar oru fen",
    evidencia: evNoEspecificada,
    categoria: "senal_s2_dia9_vso_copulativo"
  ),
  CasoEsperado(
    id: 18,
    entrada: "¿A quién escuchan ustedes?",
    kethariEsperado: "sem ulesh rhu ka",
    ozhEsperado: "ʔanem tho shavi wis",
    evidencia: evInferido,
    categoria: "senal_s2_dia9_a_quien_objeto"
  ),
  CasoEsperado(
    id: 19,
    entrada: "Nosotros vimos veintiséis estrellas.",
    kethariEsperado: "anir mok-ra sorinesh korok",
    ozhEsperado: "ʔoka ʔim mar ʔenka dav-sab ral",
    evidencia: evNoEspecificada,
    categoria: "senal_s2_dia10_veintiseis"
  ),
  CasoEsperado(
    id: 20,
    entrada: "Ellos no quieren paz.",
    kethariEsperado: "iresh parn nuthal",
    ozhEsperado: "ne lom tho oruvi ilu",
    evidencia: evInferido,
    categoria: "senal_s2_dia10_negacion"
  ),
  CasoEsperado(
    id: 21,
    entrada: "Antes ellos visitaron nuestro mundo.",
    kethariEsperado: "iresh anir vael dunok",
    ozhEsperado: "ʔoka kesh zi oruvi thüm ʔenka",
    evidencia: evObservacionDirecta,
    categoria: "senal_s2_dia8_posesivo_nuestro"
  ),
  CasoEsperado(
    id: 22,
    entrada: "¿Qué quieren ustedes?",
    kethariEsperado: "kel ulesh thal ka",
    ozhEsperado: "ʔalom mar shavi wu",
    evidencia: evNoEspecificada,
    categoria: "pregunta_que_vs_transitivo"
  ),
  CasoEsperado(
    id: 23,
    entrada: "¿Dónde está tu planeta?",
    kethariEsperado: "dor ul vael mi ka",
    ozhEsperado: "ʔaha mar thüm sha wor",
    evidencia: evNoEspecificada,
    categoria: "pregunta_donde_posesivo_sujeto"
  ),
  CasoEsperado(
    id: 24,
    entrada: "¿Cuántas naves llegaron?",
    kethariEsperado: "kai kumesh vinok ka",
    ozhEsperado: "ʔoka ʔasur mar gor wak",
    evidencia: evNoEspecificada,
    categoria: "pregunta_cuantas_plural"
  ),
  CasoEsperado(
    id: 25,
    entrada: "¿Quieres quince ciclos?",
    kethariEsperado: "ul ra-sel lunesh thal ka",
    ozhEsperado: "ʔalom mar sha ois-ulo drüm",
    evidencia: evNoEspecificada,
    categoria: "pregunta_sino_sujeto_tacito"
  ),
  CasoEsperado(
    id: 26,
    entrada: "¿Cuándo van a llegar?",
    kethariEsperado: "kom iresh vinime ka",
    ozhEsperado: "venu ʔasur mar oruvi wem",
    evidencia: evNoEspecificada,
    categoria: "futuro_perifrastico_ir_a"
  ),
  CasoEsperado(
    id: 27,
    entrada: "Vamos a escuchar su mensaje.",
    kethariEsperado: "anul ir ombra rhuime",
    ozhEsperado: "venu nem mar ʔenka vesh oru",
    evidencia: evNoEspecificada,
    categoria: "futuro_perifrastico_posesivo_su"
  ),
  CasoEsperado(
    id: 28,
    entrada: "Ellos querían paz.",
    kethariEsperado: "iresh parn thalok",
    ozhEsperado: "ʔoka lom mar oruvi ilu",
    evidencia: evNoEspecificada,
    categoria: "preterito_imperfecto"
  ),
  CasoEsperado(
    id: 29,
    entrada: "Mi hogar.",
    kethariEsperado: "an hosk",
    ozhEsperado: "beth ʔen",
    evidencia: evNoEspecificada,
    categoria: "posesivo_mi"
  ),
  CasoEsperado(
    id: 30,
    entrada: "Tu nave visita nuestro planeta.",
    kethariEsperado: "ul kum anul vael dun",
    ozhEsperado: "kesh mar gor sha thüm ʔenka",
    evidencia: evNoEspecificada,
    categoria: "posesivo_sujeto_y_objeto"
  ),
  CasoEsperado(
    id: 31,
    entrada: "Quince naves envían mensajes.",
    kethariEsperado: "ra-sel kumesh ombraesh sal",
    ozhEsperado: "dra mar ois-ulo gor vesh",
    evidencia: evNoEspecificada,
    categoria: "cantidad_en_sujeto_con_objeto"
  ),
  CasoEsperado(
    id: 32,
    entrada: "Llegaron 9.999 naves.",
    kethariEsperado: "ti-ti-mok-ti-mok-sel kumesh vinok",
    ozhEsperado: "ʔoka sur mar hev-hev-hev-hev gor",
    evidencia: evNoEspecificada,
    categoria: "numero_maximo_9999_con_miles"
  ),
  CasoEsperado(
    id: 33,
    entrada: "Vimos treinta y una luces.",
    kethariEsperado: "anir pai-ti zettesh korok",
    ozhEsperado: "ʔoka ʔim mar ʔenka kru-ois osk",
    evidencia: evNoEspecificada,
    categoria: "compuesto_un_una_plural_ces"
  ),
  CasoEsperado(
    id: 34,
    entrada: "Visitamos los hogares.",
    kethariEsperado: "anul hoskesh dun",
    ozhEsperado: "kesh mar ʔenka beth",
    evidencia: evNoEspecificada,
    categoria: "plural_es_sujeto_tacito"
  ),
  CasoEsperado(
    id: 35,
    entrada: "¿Tu quieres aguat?",
    kethariEsperado: "ul dahl thal ka",
    ozhEsperado: "ʔalom mar sha naʔ",
    evidencia: evNoEspecificada,
    categoria: "sin_tilde_y_typo_levenshtein"
  ),
  CasoEsperado(
    id: 36,
    entrada: "Esperamos un ano.",
    kethariEsperado: "anul sorlun tep",
    ozhEsperado: "bo mar ʔenka drümak",
    evidencia: evNoEspecificada,
    categoria: "sin_enye_ano_a_anio"
  ),
  CasoEsperado(
    id: 37,
    entrada: "cuando vienen ustedes",
    kethariEsperado: "kom ulesh vin ka",
    ozhEsperado: "ʔasur mar shavi wem",
    evidencia: evNoEspecificada,
    categoria: "sin_tilde_y_sin_signos"
  ),
  CasoEsperado(
    id: 38,
    entrada: "Vimos seres vivos.",
    kethariEsperado: "anir yorresh korok",
    ozhEsperado: "ʔoka ʔim mar ʔenka fen",
    evidencia: evNoEspecificada,
    categoria: "multipalabra_ser_vivo_plural"
  )
]

proc ejecutarCasosEsperados*(rutaBD: string, versionNombre: string = "motor-1"): int =
  let db = abrirBase(rutaBD)
  defer: cerrarBase(db)

  let versionId = obtenerVersion(db, versionNombre)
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

  var aprobados = 0
  for caso in casos:
    let flujo = analizarYCorregir(
      caso.entrada, palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
    )
    let resSint = parseOracion(ctx, flujo.final)
    doAssert resSint.estado == ceValido,
      "Caso #" & $caso.id & " (" & caso.entrada & "): sintaxis fallo -> " & resSint.motivo

    var ri = resSint.ri
    ri.evidencia = caso.evidencia

    let candK = generarKethari(genK, ri)
    doAssert candK.estado == ceValido,
      "Caso #" & $caso.id & " Kethari fallo -> " & candK.motivo
    doAssert candK.texto == caso.kethariEsperado,
      "Caso #" & $caso.id & " Kethari: esperado '" & caso.kethariEsperado & "', obtenido '" & candK.texto & "'"

    let vk = validarKethari(valK, candK.texto)
    doAssert vk.valido,
      "Caso #" & $caso.id & " Validador Kethari rechazo salida valida: " & vk.motivo

    block:
      let motivo = validarPredicadoKethari(ri, vk)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarPredicadoKethari: " & motivo
    block:
      let motivo = validarEntidadesKethari(ri, valK, vk)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarEntidadesKethari: " & motivo
    block:
      let motivo = validarCantidadesKethari(ri, valK, vk)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarCantidadesKethari: " & motivo
    block:
      let motivo = validarClusividadKethari(ri, valK, vk)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarClusividadKethari: " & motivo

    let candO = generarOzh(genO, ri)
    doAssert candO.estado == ceValido,
      "Caso #" & $caso.id & " Ozh fallo -> " & candO.motivo
    doAssert candO.texto == caso.ozhEsperado,
      "Caso #" & $caso.id & " Ozh: esperado '" & caso.ozhEsperado & "', obtenido '" & candO.texto & "'"

    let vo = validarOzh(valO, candO.texto)
    doAssert vo.valido,
      "Caso #" & $caso.id & " Validador Ozh rechazo salida valida: " & vo.motivo

    block:
      let motivo = validarPredicadoOzh(ri, valO, vo)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarPredicadoOzh: " & motivo
    block:
      let motivo = validarEntidadesOzh(ri, valO, vo)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarEntidadesOzh: " & motivo
    block:
      let motivo = validarCantidadesOzh(ri, valO, vo)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarCantidadesOzh: " & motivo
    block:
      let motivo = validarEvidencialidadOzh(ri, valO, vo)
      doAssert motivo.len == 0,
        "Caso #" & $caso.id & " (" & caso.entrada & ") validarEvidencialidadOzh: " & motivo

    if caso.evidencia == evNoEspecificada and ri.verbo.concepto.len > 0:
      doAssert "D017" in candO.traza.join(" "),
        "Caso #" & $caso.id & ": falta nota D017 en evidencia por defecto"

    inc aprobados

  result = aprobados

when isMainModule:
  let ruta =
    if paramCount() > 0:
      paramStr(1)
    else:
      "BD/datos/BaseAxios_verificada.db"

  let versionNombre =
    if paramCount() > 1:
      paramStr(2)
    else:
      "motor-1"

  echo "Version evaluada: ", versionNombre

  let total = ejecutarCasosEsperados(
    ruta,
    versionNombre
  )

  echo "Pruebas de casos esperados: ",
    total, " de ", casos.len, " pares OK"