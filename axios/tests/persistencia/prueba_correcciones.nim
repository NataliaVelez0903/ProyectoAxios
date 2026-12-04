import std/os
import db_connector/db_sqlite
import base_datos
import analisis_palabras
import registro_correcciones
import corrector

proc main() =

  if paramCount() != 1:
    quit(
      "Uso: prueba_correcciones <copia_de_la_base>",
      QuitFailure
    )

  let db = abrirBase(paramStr(1))

  defer:
    cerrarBase(db)

  let versionId = obtenerVersion(
    db,
    "morfologia-3"
  )

  let normalizacion = cargarReglasNormalizacion(
    db,
    versionId
  )

  let numeros = cargarReglasNumericas(
    db,
    versionId
  )

  let morfologia = cargarReglasMorfologicas(
    db,
    versionId
  )

  let vocabulario = cargarVocabularioEspanol(
    db,
    versionId
  )

  # Analizar el texto de prueba.
  let analisis = analizarTexto(
    "año aguat envio",
    vocabulario,
    normalizacion,
    numeros,
    morfologia
  )

  doAssert analisis.tokens.len == 3

  doAssert "agua" in
    analisis.palabras[1].correccion.candidatos

  doAssert analisis.palabras[2].correccion.estado ==
    ecAmbigua

  # No seleccionar ninguna correccion debe conservar
  # el texto y sus ambiguedades.
  let sinCambios = aplicarCorrecciones(
    analisis,
    []
  )

  doAssert sinCambios.textoCorregido ==
    analisis.normalizado

  doAssert sinCambios.correcciones.len == 0

  # Seleccionar las correcciones que se aceptaran.
  let selecciones = [
    SeleccionCorreccion(
      indiceToken: 1,
      reemplazo: "agua"
    ),

    SeleccionCorreccion(
      indiceToken: 2,
      reemplazo: "envió"
    )
  ]

  # Registrar una pregunta en la copia de la base.
  let preguntaId = registrarPregunta(
    db,
    versionId,
    analisis.original
  )

  guardarNormalizacion(
    db,
    preguntaId,
    analisis.normalizado
  )

  # Rechazar una correccion que no pertenece
  # a las sugerencias.
  var rechazada = false

  try:

    discard guardarCorrecciones(
      db,
      preguntaId,
      versionId,
      analisis,
      [
        SeleccionCorreccion(
          indiceToken: 1,
          reemplazo: "nave"
        )
      ]
    )

  except ValueError:

    rechazada = true

  doAssert rechazada

  # Verificar que la correccion invalida no se guardo.
  doAssert db.getValue(sql"""
    SELECT COUNT(*)
    FROM correcciones
    WHERE pregunta_id = ?
  """, preguntaId) == "0"

  doAssert db.getValue(sql"""
    SELECT texto_corregido IS NULL
    FROM preguntas
    WHERE id = ?
  """, preguntaId) == "1"

  # Aplicar y guardar las correcciones validas.
  let resultado = guardarCorrecciones(
    db,
    preguntaId,
    versionId,
    analisis,
    selecciones
  )

  # Comprobar el texto corregido.
  doAssert resultado.textoCorregido ==
    "año agua envió"

  doAssert resultado.correcciones.len == 2

  # Comprobar la primera correccion.
  doAssert resultado.correcciones[0].inicio == 4
  doAssert resultado.correcciones[0].fin == 9
  doAssert resultado.correcciones[0].distancia == 1

  # Comprobar la segunda correccion.
  doAssert resultado.correcciones[1].inicio == 10
  doAssert resultado.correcciones[1].fin == 15
  doAssert resultado.correcciones[1].distancia == 0

  # Verificar que el texto original se conserve.
  doAssert db.getValue(sql"""
    SELECT texto_original
    FROM preguntas
    WHERE id = ?
  """, preguntaId) == analisis.original

  # Verificar que el texto normalizado se conserve.
  doAssert db.getValue(sql"""
    SELECT texto_normalizado
    FROM preguntas
    WHERE id = ?
  """, preguntaId) == analisis.normalizado

  # Verificar el texto corregido en SQLite.
  doAssert db.getValue(sql"""
    SELECT texto_corregido
    FROM preguntas
    WHERE id = ?
  """, preguntaId) == resultado.textoCorregido

  # Verificar la cantidad de correcciones guardadas.
  doAssert db.getValue(sql"""
    SELECT COUNT(*)
    FROM correcciones
    WHERE pregunta_id = ?
  """, preguntaId) == "2"

  # Verificar la traza del procesamiento.
  doAssert db.getValue(sql"""
    SELECT COUNT(*)
    FROM trazas
    WHERE pregunta_id = ?
      AND fase = 'correccion_ortografica'
  """, preguntaId) == "1"

  # La pregunta debe quedar pendiente para las
  # siguientes fases del proyecto.
  doAssert db.getValue(sql"""
    SELECT estado
    FROM preguntas
    WHERE id = ?
  """, preguntaId) == "pendiente"

  # Evitar que se registren dos veces las correcciones.
  var duplicada = false

  try:

    discard guardarCorrecciones(
      db,
      preguntaId,
      versionId,
      analisis,
      selecciones
    )

  except ValueError:

    duplicada = true

  doAssert duplicada

  doAssert db.getValue(sql"""
    SELECT COUNT(*)
    FROM correcciones
    WHERE pregunta_id = ?
  """, preguntaId) == "2"

  # Analizar nuevamente el texto corregido.
  let reanalisis = analizarTexto(
    resultado.textoCorregido,
    vocabulario,
    normalizacion,
    numeros,
    morfologia
  )

  # La palabra envió debe tener una sola
  # interpretacion verbal.
  doAssert reanalisis.palabras[2].interpretaciones.len == 1

  doAssert reanalisis.palabras[2].interpretaciones[0].infinitivo ==
    "enviar"

  doAssert reanalisis.palabras[2].interpretaciones[0].tiempo ==
    "preterito"

  # Una palabra valida no debe modificarse.
  let valida = analizarTexto(
    "agua",
    vocabulario,
    normalizacion,
    numeros,
    morfologia
  )

  var cambioValidoRechazado = false

  try:

    discard aplicarCorrecciones(
      valida,
      [
        SeleccionCorreccion(
          indiceToken: 0,
          reemplazo: "nave"
        )
      ]
    )

  except ValueError:

    cambioValidoRechazado = true

  doAssert cambioValidoRechazado

  # Mostrar los resultados.
  echo "Original: ", analisis.original

  echo "Corregido: ", resultado.textoCorregido

  echo "Correcciones guardadas: ",
       resultado.correcciones.len

  echo "Pregunta ID: ", preguntaId

  echo ""

  echo "Pruebas de registro de correcciones: OK"


when isMainModule:
  main()
