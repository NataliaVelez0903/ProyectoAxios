import std/[unicode, strutils, options]
import db_connector/db_sqlite
import analisis_palabras
import corrector

type
  SeleccionCorreccion* = object
    indiceToken*: int
    reemplazo*: string

  CorreccionAceptada* = object
    indiceToken*: int
    inicio*: int
    fin*: int
    original*: string
    reemplazo*: string
    distancia*: int

  ResultadoCorrecciones* = object
    textoCorregido*: string
    correcciones*: seq[CorreccionAceptada]


proc aplicarCorrecciones*(
  analisis: ResultadoAnalisis,
  selecciones: openArray[SeleccionCorreccion]
): ResultadoCorrecciones =

  # Una sola seleccion por token.
  for i, seleccion in selecciones:
    for j in 0 ..< i:
      if selecciones[j].indiceToken == seleccion.indiceToken:
        raise newException(
          ValueError,
          "Token seleccionado dos veces"
        )

  let caracteres = analisis.normalizado.toRunes()

  var cursor = 0

  # Las palabras aparecen en el orden de los tokens.
  for palabra in analisis.palabras:

    for seleccion in selecciones:

      if palabra.indiceToken != seleccion.indiceToken:
        continue

      let evaluacion = palabra.correccion
      let token = palabra.token

      # Validar la correccion seleccionada.
      if evaluacion.estado notin {
        ecEquivalente,
        ecSugerida,
        ecAmbigua
      } or
         seleccion.reemplazo notin evaluacion.candidatos or
         seleccion.reemplazo == token.lexema or
         evaluacion.distancia < 0:

        raise newException(
          ValueError,
          "Correccion no permitida: " & token.lexema
        )

      # Validar las posiciones del token.
      if token.inicio < cursor or
         token.fin <= token.inicio or
         token.fin > caracteres.len:

        raise newException(
          ValueError,
          "Posiciones de token invalidas"
        )

      # Confirmar que las posiciones corresponden
      # al texto normalizado.
      var fragmento = ""

      for i in token.inicio ..< token.fin:
        fragmento.add($caracteres[i])

      if fragmento != token.lexema:

        raise newException(
          ValueError,
          "El token no coincide con su posicion"
        )

      # Copiar el texto anterior al token.
      for i in cursor ..< token.inicio:
        result.textoCorregido.add($caracteres[i])

      # Aplicar el reemplazo aceptado.
      result.textoCorregido.add(seleccion.reemplazo)

      cursor = token.fin

      # Registrar la informacion de la correccion.
      result.correcciones.add(CorreccionAceptada(
        indiceToken: palabra.indiceToken,
        inicio: token.inicio,
        fin: token.fin,
        original: token.lexema,
        reemplazo: seleccion.reemplazo,
        distancia: evaluacion.distancia
      ))

  # Verificar que todas las selecciones correspondan
  # a palabras existentes.
  if result.correcciones.len != selecciones.len:

    raise newException(
      ValueError,
      "Una seleccion no corresponde a una palabra"
    )

  # Copiar el resto del texto, incluyendo espacios y signos.
  for i in cursor ..< caracteres.len:
    result.textoCorregido.add($caracteres[i])


proc coincideSingularPlural(
  sing, plur: string,
  reglasSintaxis: openArray[tuple[clave, valor: string]]
): bool =

  for r in reglasSintaxis:

    if r.clave.startsWith("sintaxis.plural.regla."):

      let sufijo = r.clave[
        "sintaxis.plural.regla.".len .. ^1
      ]

      if r.valor.len > 0:

        if sing.endsWith(r.valor):

          let esperado =
            sing[0 ..< sing.len - r.valor.len] & sufijo

          if esperado == plur:
            return true

      else:

        if sing & sufijo == plur:
          return true

  result = false


proc esParSingularPlural(
  a, b: string,
  reglasSintaxis: openArray[tuple[clave, valor: string]]
): tuple[esPar: bool, singular, plural: string] =

  ## Comprueba usando las reglas de plural de SQLite
  ## si dos candidatos corresponden al mismo lema.

  if coincideSingularPlural(a, b, reglasSintaxis):
    return (true, a, b)

  if coincideSingularPlural(b, a, reglasSintaxis):
    return (true, b, a)

  result = (false, "", "")


proc contextoAnteriorEsPlural(
  analisis: ResultadoAnalisis,
  indiceToken: int,
  reglasSintaxis: openArray[tuple[clave, valor: string]]
): bool =

  if indiceToken <= 0:
    return false

  # Verificar si el token anterior cierra una cantidad > 1.
  for num in analisis.numeros:

    if num.hastaToken == indiceToken and
       num.valor.isSome and
       num.valor.get() > 1:

      return true

  # Verificar articulos y posesivos plurales desde SQLite.
  let prev = analisis.tokens[indiceToken - 1].lexema

  for r in reglasSintaxis:

    if r.clave == "sintaxis.articulo." & prev and
       r.valor == "plural":

      return true

    if r.clave == "sintaxis.posesivo." & prev and
       r.valor.endsWith("|plural"):

      return true

  result = false


proc esDuplicacionAccidental(
  original, reemplazo: string
): bool =

  let caracteres = original.toRunes()

  # Debe existir exactamente un caracter adicional.
  if caracteres.len != unicode.runeLen(reemplazo) + 1:
    return false

  # Comprobar si eliminar un caracter repetido
  # produce exactamente el candidato del vocabulario.
  for i in 1 ..< caracteres.len:

    if caracteres[i] != caracteres[i - 1]:
      continue

    var reconstruida = ""

    for j in 0 ..< caracteres.len:

      if j != i:
        reconstruida.add($caracteres[j])

    if reconstruida == reemplazo:
      return true

  result = false


proc seleccionarCorreccionesAutomaticas*(
  analisis: ResultadoAnalisis,
  reglasSintaxis: openArray[
    tuple[clave, valor: string]
  ] = @[]
): seq[SeleccionCorreccion] =

  # Consultar la politica de correccion desde SQLite.
  let duplicacionAutomatica = parametroCorrector(
    reglasSintaxis,
    "sintaxis.corrector.duplicacion.automatico",
    0
  ) == 1

  let distanciaMaxima = parametroCorrector(
    reglasSintaxis,
    "sintaxis.corrector.duplicacion.distancia_maxima",
    0
  )

  # Validar la configuracion.
  if distanciaMaxima < 0:

    raise newException(
      ValueError,
      "Distancia maxima de correccion invalida en SQLite"
    )

  for palabra in analisis.palabras:

    let eval = palabra.correccion
    var elegido = ""

    # 1. Nunca modificar palabras validas.
    if eval.estado == ecValida:
      continue

    # 2. Aceptar equivalencias ortograficas unicas.
    if eval.estado == ecEquivalente and
       eval.candidatos.len == 1:

      elegido = eval.candidatos[0]

    elif eval.estado in {ecSugerida, ecAmbigua}:

      # 3. Consultar correcciones autorizadas en SQLite.
      for regla in reglasSintaxis:

        if regla.clave ==
           "sintaxis.corrector.auto." &
           palabra.token.lexema and
           regla.valor in eval.candidatos:

          elegido = regla.valor
          break

      # 4. Correccion general mediante Levenshtein.
      # La activacion y el limite se recuperan desde SQLite.
      if duplicacionAutomatica and
         elegido.len == 0 and
         eval.estado == ecSugerida and
         eval.candidatos.len == 1 and
         eval.distancia > 0 and
         eval.distancia <= distanciaMaxima and
         palabra.interpretaciones.len == 0:

        let candidato = eval.candidatos[0]

        if esDuplicacionAccidental(
          palabra.token.lexema,
          candidato
        ):

          elegido = candidato

    # 5. Registrar solamente correcciones aceptadas.
    if elegido.len > 0 and
       elegido != palabra.token.lexema:

      result.add(SeleccionCorreccion(
        indiceToken: palabra.indiceToken,
        reemplazo: elegido
      ))


proc analizarYCorregir*(
  texto: string,
  palabras: openArray[string],
  reglasNormalizacion: openArray[
    tuple[clave, valor: string]
  ],
  reglasNumericas: openArray[
    tuple[clave, valor: string]
  ],
  reglasMorfologicas: openArray[
    tuple[clave, valor: string]
  ],
  reglasSintaxis: openArray[
    tuple[clave, valor: string]
  ] = @[],
  verbosDiccionario: openArray[string] = @[],
  sustantivos: openArray[string] = @[]
): tuple[
  inicial: ResultadoAnalisis,
  correcciones: ResultadoCorrecciones,
  final: ResultadoAnalisis
] =

  ## Ejecuta normalizacion, AFD y correccion ortografica.
  ## Si existen correcciones aceptadas, vuelve a analizar
  ## el texto corregido antes de enviarlo al parser.

  let inicial = analizarTexto(
    texto,
    palabras,
    reglasNormalizacion,
    reglasNumericas,
    reglasMorfologicas,
    reglasSintaxis,
    verbosDiccionario,
    sustantivos
  )

  let selecciones = seleccionarCorreccionesAutomaticas(
    inicial,
    reglasSintaxis
  )

  let correcciones = aplicarCorrecciones(
    inicial,
    selecciones
  )

  if correcciones.correcciones.len > 0:

    var final = analizarTexto(
      correcciones.textoCorregido,
      palabras,
      reglasNormalizacion,
      reglasNumericas,
      reglasMorfologicas,
      reglasSintaxis,
      verbosDiccionario,
      sustantivos
    )

    final.original = texto

    result = (
      inicial: inicial,
      correcciones: correcciones,
      final: final
    )

  else:

    result = (
      inicial: inicial,
      correcciones: correcciones,
      final: inicial
    )


proc guardarCorrecciones*(
  db: DbConn,
  preguntaId: int64,
  versionId: string,
  analisis: ResultadoAnalisis,
  selecciones: openArray[SeleccionCorreccion]
): ResultadoCorrecciones =

  result = aplicarCorrecciones(
    analisis,
    selecciones
  )

  # Iniciar una transaccion.
  db.exec(sql"BEGIN IMMEDIATE")

  try:

    # Actualizar el texto corregido de la pregunta.
    let filas = db.execAffectedRows(sql"""
      UPDATE preguntas
      SET texto_corregido = ?
      WHERE id = ?
        AND version_id = ?
        AND estado = 'pendiente'
        AND texto_original = ?
        AND texto_normalizado = ?
        AND texto_corregido IS NULL
        AND NOT EXISTS (
          SELECT 1
          FROM correcciones
          WHERE pregunta_id = preguntas.id
        )
    """,
      result.textoCorregido,
      preguntaId,
      versionId,
      analisis.original,
      analisis.normalizado
    )

    if filas != 1:

      raise newException(
        ValueError,
        "Pregunta no disponible, incompatible o ya corregida"
      )

    # Guardar cada correccion aceptada.
    for correccion in result.correcciones:

      db.exec(sql"""
        INSERT INTO correcciones (
          pregunta_id,
          inicio,
          fin,
          original,
          reemplazo,
          distancia
        )
        VALUES (?, ?, ?, ?, ?, ?)
      """,
        preguntaId,
        correccion.inicio,
        correccion.fin,
        correccion.original,
        correccion.reemplazo,
        correccion.distancia
      )

    # Registrar la traza de la correccion ortografica.
    db.exec(sql"""
      INSERT INTO trazas (
        pregunta_id,
        paso,
        fase,
        entrada,
        salida,
        estado
      )
      SELECT
        p.id,
        (
          SELECT COALESCE(MAX(t.paso), 0) + 1
          FROM trazas t
          WHERE t.pregunta_id = p.id
        ),
        'correccion_ortografica',
        p.texto_normalizado,
        p.texto_corregido,
        'ok'
      FROM preguntas p
      WHERE p.id = ?
    """, preguntaId)

    # Confirmar los cambios.
    db.exec(sql"COMMIT")

  except CatchableError:

    # Deshacer los cambios si ocurre un error.
    db.exec(sql"ROLLBACK")

    raise