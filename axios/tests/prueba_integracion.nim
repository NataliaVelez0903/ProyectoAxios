import std/[os, options]
import base_datos
import analisis_palabras
import registro_correcciones
import corrector
import datos_destino
import representacion_intermedia
import sintactico
import generador_kethari
import generador_ozh
import validador_kethari
import validador_ozh
import cargar_conocimiento
import casos_esperados

proc probarAnalisisEntrada(rutaBD: string) =
  let db = abrirBase(rutaBD)
  defer: cerrarBase(db)

  let versionId = obtenerVersion(db, "morfologia-3")
  let reglasNormalizacion = cargarReglasNormalizacion(db, versionId)
  let reglasNumericas = cargarReglasNumericas(db, versionId)
  let reglasMorfologicas = cargarReglasMorfologicas(db, versionId)
  let vocabulario = cargarVocabularioEspanol(db, versionId)

  # 1. Prueba integrada de normalizacion, AFD, numeros y perifrasis.
  let completa = analizarTexto(
    "¿Cuándo van a llegar treinta y dos?",
    vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert completa.original == "¿Cuándo van a llegar treinta y dos?"
  doAssert completa.tokens.len == 9
  doAssert completa.numeros.len == 1
  doAssert completa.numeros[0].valor == some(32)
  doAssert completa.perifrasis.len == 1
  doAssert completa.perifrasis[0].principal.infinitivo == "llegar"
  doAssert completa.perifrasis[0].persona == 3
  doAssert completa.perifrasis[0].numero == "plural"

  for palabra in completa.palabras:
    if palabra.token.lexema in ["van", "a", "llegar"]:
      doAssert palabra.correccion.estado == ecValida

  # 2. Conjugacion valida no se altera.
  let valida = analizarTexto(
    "llegaron", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert valida.palabras[0].correccion.estado == ecValida
  doAssert valida.palabras[0].interpretaciones[0].tiempo == "preterito"

  # 3. Conservacion de ambiguedades (hablamos, fui, envio).
  let hablamos = analizarTexto(
    "hablamos", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert hablamos.palabras[0].correccion.estado == ecValida
  doAssert hablamos.palabras[0].interpretaciones.len == 2

  let fui = analizarTexto(
    "fui", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert fui.palabras[0].correccion.estado == ecValida
  doAssert fui.palabras[0].interpretaciones.len == 2

  let envio = analizarTexto(
    "envio", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert envio.palabras[0].correccion.estado == ecAmbigua
  doAssert envio.palabras[0].interpretaciones.len == 2

  # 4. Sugerencia ortografica y entrada vacia.
  let errorOrt = analizarTexto(
    "aguat", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert "agua" in errorOrt.palabras[0].correccion.candidatos

  let vacia = analizarTexto(
    "", vocabulario, reglasNormalizacion, reglasNumericas, reglasMorfologicas
  )
  doAssert vacia.tokens.len == 0

proc probarRetencionesYValidadores(rutaBD: string) =
  let db = abrirBase(rutaBD)
  defer: cerrarBase(db)

  let versionId = obtenerVersion(db, "motor-1")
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

  # A. Retencion del verbo "ir" (no documentado en el manual) y palabras desconocidas.
  for fraseRetenida in [
    "Nosotros fuimos al hogar.",
    "Voy al planeta.",
    "¿Quieren comida?",
    "Tu planeta azul.",
    "xyz"
  ]:
    let flujo = analizarYCorregir(
      fraseRetenida, palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
    )
    let sin = parseOracion(ctx, flujo.final)
    doAssert sin.estado != ceValido,
      "Debio retener o rechazar: " & fraseRetenida
    let ck = generarKethari(genK, sin.ri)
    let co = generarOzh(genO, sin.ri)
    doAssert ck.estado != ceValido and ck.texto.len == 0,
      "Generador Kethari no debio emitir salida para: " & fraseRetenida
    doAssert co.estado != ceValido and co.texto.len == 0,
      "Generador Ozh no debio emitir salida para: " & fraseRetenida

  # B. Validador Round-Trip Kethari bloquea frases invalidas.
  for badK in [
    "¿kom ulesh vinime ka?",
    "ra-sel kum vinok",
    "kom ulesh vinime",
    "vinok anir",
    "anir sab lunesh tepime",
    "anir inventada salok",
    "thal",
    "vael ul",
    "anir 15 kumesh korok"
  ]:
    let r = validarKethari(valK, badK)
    doAssert not r.valido, "Validador Kethari debio rechazar: " & badK

  # C. Validador Round-Trip Ozh bloquea frases invalidas.
  for badO in [
    "lom oruvi ilu",
    "lom oruvi mar ilu",
    "sur mar shavi wem",
    "wem ʔasur mar shavi",
    "ʔenka lom mar ilu",
    "ʔoka sur mar ois-ulo goresh",
    "sha thüm",
    "lom mar",
    "lom mar ʔen inventada",
    "¿ʔasur mar shavi wem?"
  ]:
    let r = validarOzh(valO, badO)
    doAssert not r.valido, "Validador Ozh debio rechazar: " & badO

proc probarCargaDinamicaEHistorico(rutaBD: string) =
  # Trabajar sobre una copia temporal para no contaminar la base principal.
  let rutaCopia = getTempDir() / "axios_prueba_integracion_s2.db"
  if fileExists(rutaCopia):
    removeFile(rutaCopia)
  copyFile(rutaBD, rutaCopia)
  defer:
    if fileExists(rutaCopia):
      removeFile(rutaCopia)

  let db = abrirBase(rutaCopia)
  defer: cerrarBase(db)

  let verAntes = obtenerVersionActual(db)
  let fechaAntes = obtenerVersionConFecha(db, verAntes.id).creadaEn

  # Cargar senales_semana2.txt con fecha explicita posterior (simula semana 2 sin recompilar).
  let carga = cargarArchivoConocimiento(db, "senales_semana2.txt", "2026-12-05 12:00:00")
  doAssert carga.senalesProcesadas == 6
  doAssert carga.correccionesAplicadas == 1

  # 1. En la version actual, teka -> territorio_reclamado (solo Kethari) y mak -> tierra (Ozh intacto).
  let tekaActual = consultarPalabra(db, "teka")
  doAssert tekaActual.conceptos.len == 1
  doAssert tekaActual.conceptos[0].concepto == "territorio_reclamado"
  doAssert tekaActual.conceptos[0].ozh.len == 0
  doAssert tekaActual.cambiosHistoricos.len == 1

  let makActual = consultarPalabra(db, "mak")
  doAssert makActual.conceptos.len == 1
  doAssert makActual.conceptos[0].concepto == "tierra"
  doAssert makActual.conceptos[0].kethari.len == 0
  doAssert makActual.conceptos[0].ozh.len == 1

  # 2. En la fecha previa a semana 2, teka seguia significando tierra junto con mak.
  let tekaAntes = consultarPalabra(db, "teka", fechaAntes)
  doAssert tekaAntes.conceptos.len == 1
  doAssert tekaAntes.conceptos[0].concepto == "tierra"
  doAssert tekaAntes.conceptos[0].kethari.len == 1
  doAssert tekaAntes.conceptos[0].ozh.len == 1

  # 3. Traducir la frase de semana 2 sin recompilar: Kethari valido, Ozh retenido sin inventar.
  let vid = carga.versionId
  let rNorm = cargarReglasNormalizacion(db, vid)
  let rNum = cargarReglasNumericas(db, vid)
  let rMorf = cargarReglasMorfologicas(db, vid)
  let rSint = cargarReglasSintaxis(db, vid)
  let palabras = cargarVocabularioEspanol(db, vid)
  let verbos = cargarVerbosEspanol(db, vid)
  let sustantivos = cargarSustantivosEspanol(db, vid)
  let ctx = cargarContexto(db, vid)
  let genK = cargarGenerador(db, vid, "kethari")
  let genO = cargarGenerador(db, vid, "ozh")
  let valK = cargarValidadorKethari(db, vid)

  let flujo = analizarYCorregir(
    "Ellos no quieren territorios reclamados.",
    palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
  )
  let sin = parseOracion(ctx, flujo.final)
  doAssert sin.estado == ceValido, sin.motivo
  let ck = generarKethari(genK, sin.ri)
  let co = generarOzh(genO, sin.ri)
  doAssert ck.estado == ceValido and ck.texto == "iresh tekaesh nuthal", "Got: " & ck.texto
  doAssert validarKethari(valK, ck.texto).valido
  doAssert co.estado == ceRetendido and co.texto.len == 0

  # 4. Traducir "tierra" tras semana 2: Ozh valido (mak), Kethari retenido (no usa teka).
  let flujoTierra = analizarYCorregir(
    "Queremos tierra.",
    palabras, rNorm, rNum, rMorf, rSint, verbos, sustantivos
  )
  let sinTierra = parseOracion(ctx, flujoTierra.final)
  doAssert sinTierra.estado == ceValido
  let ckT = generarKethari(genK, sinTierra.ri)
  let coT = generarOzh(genO, sinTierra.ri)
  doAssert ckT.estado == ceRetendido and ckT.texto.len == 0
  doAssert coT.estado == ceValido and coT.texto == "lom mar ʔenka mak"

proc main() =
  let ruta = if paramCount() > 0: paramStr(1) else: "BD/BaseAxios_verificada.db"

  probarAnalisisEntrada(ruta)
  echo "[1/4] Analisis de entrada (normalizador, AFD, numeros, corrector, morfologia, perifrasis): OK"

  let aprobados = ejecutarCasosEsperados(ruta)
  echo "[2/4] Bateria de ", aprobados, " pares bilingues (Kethari + Ozh + Round-Trip): OK"

  probarRetencionesYValidadores(ruta)
  echo "[3/4] Retencion de desconocidas / verbo 'ir' y bloqueo de validadores Round-Trip: OK"

  probarCargaDinamicaEHistorico(ruta)
  echo "[4/4] Carga dinamica de senales_semana2.txt, separacion teka/mak e historico por fecha: OK"

  echo ""
  echo "Pruebas de integracion: OK"

when isMainModule:
  main()
